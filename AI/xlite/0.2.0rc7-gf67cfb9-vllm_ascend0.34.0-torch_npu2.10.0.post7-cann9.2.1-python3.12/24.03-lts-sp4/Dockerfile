# syntax=docker/dockerfile:1
#
# xlite (GVirt) lightweight inference runtime for Atlas A2 / Ascend 910B
# on openEuler 24.03-LTS-SP4.
#
# The stack is pinned to the revisions validated by the GLM-5.3-Flash xlite
# benchmark:
#   vLLM         0.34.0 @ 62d4bc3c7e33b1b6c906e233e6af2d3506c482ca
#   vLLM-Ascend  0.34.0 @ 6b4d41666331194e442dc12344cdc7f335a4b4dd
#   xlite        0.2.0rc7 @ f67cfb917a713f56e5c56984857a931c7a110164 (GVirt test)
#
# XLITE_SPARSE_MLA=1 is enabled by default so that GLM-5.3-Flash keeps using
# the sparse-MLA path that the benchmark measured.

FROM quay.io/ascend/cann:9.2.1-910b-openeuler24.03-py3.12

WORKDIR /workspace

SHELL ["/bin/bash", "-c"]

LABEL author="openEuler CloudNative SIG" \
      description="xlite (GVirt) lightweight inference runtime with vLLM 0.34 + vLLM-Ascend 0.34 on Ascend A2/910B, CANN 9.2.1"

# The base image pip.conf may point at a mirror that is unreachable from the
# CI builders; use PyPI directly and add the Ascend index where needed.
ENV PIP_INDEX_URL=https://pypi.org/simple

# Harden git against the flaky CI network (HTTP/2 resets, stalled transfers).
ENV GIT_CONFIG_COUNT=4 \
    GIT_CONFIG_KEY_0=http.version \
    GIT_CONFIG_VALUE_0=HTTP/1.1 \
    GIT_CONFIG_KEY_1=http.postBuffer \
    GIT_CONFIG_VALUE_1=524288000 \
    GIT_CONFIG_KEY_2=http.lowSpeedLimit \
    GIT_CONFIG_VALUE_2=1000 \
    GIT_CONFIG_KEY_3=http.lowSpeedTime \
    GIT_CONFIG_VALUE_3=60

# Build dependencies: compilers for vLLM / vLLM-Ascend / xlite, protobuf for
# vLLM, and clang for triton-ascend.
RUN yum update -y && \
    yum install -y \
        git vim wget curl \
        protobuf protobuf-compiler protobuf-devel \
        net-tools gcc gcc-c++ make cmake \
        numactl numactl-devel libibverbs-devel hiredis-devel \
        clang patch && \
    yum clean all && rm -rf /var/cache/yum/*

# ModelScope for weight download and Ray for multi-node scheduling.
RUN python3 -m pip install --no-cache-dir \
        'modelscope<1.38' 'ray>=2.47.1,<=2.48.0' 'protobuf>3.20.0' && \
    python3 -m pip cache purge

# Rust toolchain for the vLLM Rust frontend. Use the same mirrors as the
# other Ascend images so the build does not depend on static.rust-lang.org.
ENV PATH="/root/.cargo/bin:$PATH" \
    RUSTUP_DIST_SERVER="https://mirrors.ustc.edu.cn/rust-static" \
    RUSTUP_UPDATE_ROOT="https://mirrors.ustc.edu.cn/rust-static/rustup"
RUN mkdir -p /root/.cargo && \
    printf '%s\n' \
      '[source.crates-io]' \
      'replace-with = "rsproxy-sparse"' \
      '[source.rsproxy-sparse]' \
      'registry = "sparse+https://rsproxy.cn/index/"' \
      '[net]' \
      'git-fetch-with-cli = true' \
      > /root/.cargo/config.toml && \
    curl --proto '=https' --tlsv1.2 -sSf \
      https://rsproxy.cn/rustup-init.sh -o /tmp/rustup-init.sh && \
    sh /tmp/rustup-init.sh -y --default-toolchain none && \
    rm -f /tmp/rustup-init.sh

ARG PYTORCH_INDEX_URL="https://download.pytorch.org/whl/cpu/"

# Keep the torch stack byte-for-byte aligned with the benchmark environment
# (torch 2.10.0+cpu / torchvision 0.25.0 / torchaudio 2.10.0).
RUN python3 -m pip install --no-cache-dir \
        --index-url "${PYTORCH_INDEX_URL}" \
        --extra-index-url "https://pypi.org/simple" \
        "torch==2.10.0" "torchvision==0.25.0" "torchaudio==2.10.0" && \
    python3 -m pip cache purge

# ---------------------------------------------------------------------------
# vLLM 0.34.0 from the personal mirror branch (same commit as the benchmark)
# ---------------------------------------------------------------------------
ARG VLLM_REPO="https://github.com/dengtianmin/vllm.git"
ARG VLLM_REF="test"
ARG VLLM_COMMIT="62d4bc3c7e33b1b6c906e233e6af2d3506c482ca"
RUN git init /vllm-workspace/vllm && \
    git -C /vllm-workspace/vllm remote add origin "${VLLM_REPO}" && \
    git -C /vllm-workspace/vllm fetch --depth 1 origin "${VLLM_REF}" && \
    git -C /vllm-workspace/vllm checkout --detach FETCH_HEAD && \
    test "$(git -C /vllm-workspace/vllm rev-parse HEAD)" = "${VLLM_COMMIT}"

# Build without isolation so the editable install uses the exact torch 2.10
# stack above instead of the newer torch pinned in vLLM's build-system table.
RUN python3 -m pip install --no-cache-dir \
        "cmake>=3.26.1" ninja "packaging>=24.2" \
        "setuptools>=77.0.3,<81.0.0" "setuptools-scm>=8.0" \
        "setuptools-rust>=1.9.0" wheel jinja2 && \
    VLLM_TARGET_DEVICE="empty" python3 -m pip install --no-build-isolation \
        -e "/vllm-workspace/vllm/[audio]" \
        --extra-index-url "${PYTORCH_INDEX_URL}" && \
    python3 -m pip cache purge

# Ascend does not use the CUDA triton wheel shipped with vLLM.
RUN python3 -m pip uninstall -y triton || true

RUN cd /vllm-workspace/vllm && \
    export PROTOC_INCLUDE=/usr/include && \
    python3 -m pip install -r requirements/build/rust.txt && \
    bash tools/build_rust.sh && \
    python3 -m pip cache purge

# ---------------------------------------------------------------------------
# vLLM-Ascend 0.34.0 from the personal mirror branch (same commit as the
# benchmark). Custom Ascend kernels are compiled for the A2 device family.
# ---------------------------------------------------------------------------
ARG VLLM_ASCEND_REPO="https://github.com/dengtianmin/vllm-ascend.git"
ARG VLLM_ASCEND_REF="test"
ARG VLLM_ASCEND_COMMIT="6b4d41666331194e442dc12344cdc7f335a4b4dd"
RUN git init /vllm-workspace/vllm-ascend && \
    git -C /vllm-workspace/vllm-ascend remote add origin "${VLLM_ASCEND_REPO}" && \
    git -C /vllm-workspace/vllm-ascend fetch --depth 1 origin "${VLLM_ASCEND_REF}" && \
    git -C /vllm-workspace/vllm-ascend checkout --detach FETCH_HEAD && \
    test "$(git -C /vllm-workspace/vllm-ascend rev-parse HEAD)" = "${VLLM_ASCEND_COMMIT}"

ARG SOC_VERSION="ascend910b1"
ARG MAX_JOBS
ARG CARGO_BUILD_JOBS
ENV SOC_VERSION=$SOC_VERSION

ARG ASCEND_INDEX_URL="https://mirrors.huaweicloud.com/ascend/repos/pypi https://mirrors.huaweicloud.com/ascend/repos/pypi/nightly"
ARG COMPILE_CUSTOM_KERNELS=1
RUN export PIP_EXTRA_INDEX_URL="${ASCEND_INDEX_URL}" && \
    export VLLM_BATCH_INVARIANT=1 && \
    export COMPILE_CUSTOM_KERNELS="${COMPILE_CUSTOM_KERNELS}" && \
    source /usr/local/Ascend/ascend-toolkit/set_env.sh && \
    if [ -f /usr/local/Ascend/nnal/atb/set_env.sh ]; then \
        source /usr/local/Ascend/nnal/atb/set_env.sh; \
    fi && \
    python3 -m pip install -e /vllm-workspace/vllm-ascend/ \
        --extra-index-url "${PYTORCH_INDEX_URL}" && \
    python3 -m pip cache purge

# FLA NPU kernels and memfabric device kernels used by the vLLM-Ascend A2
# runtime. Versions match the validated benchmark environment.
ARG FLA_VERSION="26.11.0.dev20261126"
RUN source /usr/local/Ascend/ascend-toolkit/set_env.sh && \
    if [ -f /usr/local/Ascend/nnal/atb/set_env.sh ]; then \
        source /usr/local/Ascend/nnal/atb/set_env.sh; \
    fi && \
    export PIP_EXTRA_INDEX_URL="${ASCEND_INDEX_URL}" && \
    TORCH_DEVICE_BACKEND_AUTOLOAD=0 mfcli kernel install --soc-version A2 --install-for-all && \
    python3 -m pip install --no-cache-dir --force-reinstall --no-deps \
        "flash-linear-attention-npu-a2==${FLA_VERSION}" && \
    python3 -m pip cache purge

# ---------------------------------------------------------------------------
# xlite from the GVirt test branch. The repository has no release tags, so
# pin the package version explicitly for both setuptools_scm and CMake.
# ---------------------------------------------------------------------------
ARG XLITE_REPO="https://atomgit.com/qq_43570675/GVirt.git"
ARG XLITE_REF="test"
ARG XLITE_COMMIT="f67cfb917a713f56e5c56984857a931c7a110164"
RUN git init /vllm-workspace/GVirt && \
    git -C /vllm-workspace/GVirt remote add origin "${XLITE_REPO}" && \
    git -C /vllm-workspace/GVirt fetch --depth 1 origin "${XLITE_REF}" && \
    git -C /vllm-workspace/GVirt checkout --detach FETCH_HEAD && \
    test "$(git -C /vllm-workspace/GVirt rev-parse HEAD)" = "${XLITE_COMMIT}"

ARG XLITE_VERSION="0.2.0rc7"
RUN source /usr/local/Ascend/ascend-toolkit/set_env.sh && \
    cd /vllm-workspace/GVirt/xlite && \
    python3 -m pip install --no-cache-dir -r requirements-build.txt \
        --extra-index-url "${PYTORCH_INDEX_URL}" && \
    SETUPTOOLS_SCM_PRETEND_VERSION="${XLITE_VERSION}" \
    python3 -m pip install --no-cache-dir --no-build-isolation . \
        --extra-index-url "${PYTORCH_INDEX_URL}" && \
    python3 -c "import pathlib, xlite; lib = pathlib.Path(xlite.__file__).parent / 'lib'; need = ['libxlite.so', 'libxlite_kernels_common_npu.so', 'libxlite_kernels_bf16_npu.so', 'libxlite_kernels_f16_npu.so']; missing = [n for n in need if not (lib / n).is_file()]; assert not missing, 'missing xlite libs: %s' % missing; print('xlite', xlite.__version__, 'libs ok')" && \
    python3 -m pip cache purge

# Keep the benchmark's sparse-MLA routing on by default for GLM-5.3-Flash.
ENV XLITE_SPARSE_MLA=1

# Drop build trees but keep the pinned source checkouts for inspection and
# editable installs.
RUN rm -rf \
        /vllm-workspace/vllm/build \
        /vllm-workspace/vllm-ascend/build \
        /vllm-workspace/GVirt/xlite/build \
        /vllm-workspace/GVirt/xlite/cmake_build && \
    python3 -m pip cache purge

RUN echo 'export LD_LIBRARY_PATH=$LD_LIBRARY_PATH:/usr/local/lib' >> /root/.bashrc && \
    echo 'source /usr/local/Ascend/ascend-toolkit/set_env.sh' >> /root/.bashrc && \
    echo 'if [ -f /usr/local/Ascend/nnal/atb/set_env.sh ]; then source /usr/local/Ascend/nnal/atb/set_env.sh; fi' >> /root/.bashrc && \
    python3 -m pip list | grep -E '^(vllm|vllm-ascend|xlite|torch|torch-npu|triton|triton-ascend) '

CMD ["/bin/bash"]
