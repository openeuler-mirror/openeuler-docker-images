# syntax=docker/dockerfile:1

FROM quay.io/ascend/cann:9.2.1-910b-openeuler24.03-py3.12

WORKDIR /workspace

SHELL ["/bin/bash", "-c"]

LABEL author="openEuler CloudNative SIG" \
      description="xlite (GVirt) lightweight inference runtime with vLLM 0.34 + vLLM-Ascend 0.34 on Ascend A2/910B, CANN 9.2.1"

ENV PIP_INDEX_URL=https://mirrors.huaweicloud.com/repository/pypi/simple
ENV PIP_EXTRA_INDEX_URL="https://mirror.sjtu.edu.cn/pytorch-wheels/cpu/ https://mirrors.huaweicloud.com/ascend/repos/pypi https://mirrors.huaweicloud.com/ascend/repos/pypi/nightly"

ENV GIT_CONFIG_COUNT=4 \
    GIT_CONFIG_KEY_0=http.version \
    GIT_CONFIG_VALUE_0=HTTP/1.1 \
    GIT_CONFIG_KEY_1=http.postBuffer \
    GIT_CONFIG_VALUE_1=524288000 \
    GIT_CONFIG_KEY_2=http.lowSpeedLimit \
    GIT_CONFIG_VALUE_2=1000 \
    GIT_CONFIG_KEY_3=http.lowSpeedTime \
    GIT_CONFIG_VALUE_3=60

RUN yum update -y && \
    yum install -y \
        git vim wget curl \
        protobuf protobuf-compiler protobuf-devel \
        net-tools gcc gcc-c++ make cmake \
        numactl numactl-devel libibverbs-devel hiredis-devel \
        clang patch && \
    yum clean all && rm -rf /var/cache/yum/*

ENV PATH="/root/.cargo/bin:$PATH" \
    RUSTUP_DIST_SERVER="https://mirror.sjtu.edu.cn/rust-static" \
    RUSTUP_UPDATE_ROOT="https://mirror.sjtu.edu.cn/rust-static/rustup"
RUN mkdir -p /root/.cargo && \
    printf '%s\n' \
      '[source.crates-io]' \
      'replace-with = "sjtu-sparse"' \
      '[source.sjtu-sparse]' \
      'registry = "sparse+https://mirror.sjtu.edu.cn/crates.io-index/"' \
      '[net]' \
      'git-fetch-with-cli = true' \
      > /root/.cargo/config.toml && \
    curl -sSfL \
      https://mirror.sjtu.edu.cn/rust-static/rustup/dist/aarch64-unknown-linux-gnu/rustup-init \
      -o /tmp/rustup-init && \
    chmod +x /tmp/rustup-init && \
    /tmp/rustup-init -y --default-toolchain none && \
    rm -f /tmp/rustup-init

RUN python3 -m pip install --no-cache-dir \
        "torch==2.10.0" "torchvision==0.25.0" "torchaudio==2.10.0" && \
    python3 -m pip cache purge

# vLLM 0.34.0
RUN git clone --depth 1 --branch "test" "https://github.com/dengtianmin/vllm.git" /vllm-workspace/vllm && \
    test "$(git -C /vllm-workspace/vllm rev-parse HEAD)" = "62d4bc3c7e33b1b6c906e233e6af2d3506c482ca"

# --no-build-isolation: reuse the pinned torch 2.10 stack instead of vLLM's build-system pins.
RUN python3 -m pip install --no-cache-dir \
        "cmake>=3.26.1" ninja "packaging>=24.2" \
        "setuptools>=77.0.3,<81.0.0" "setuptools-scm>=8.0" \
        "setuptools-rust>=1.9.0" wheel jinja2 && \
    VLLM_TARGET_DEVICE="empty" python3 -m pip install --no-build-isolation \
        -e "/vllm-workspace/vllm/[audio]" && \
    python3 -m pip cache purge

RUN python3 -m pip uninstall -y triton || true

RUN cd /vllm-workspace/vllm && \
    export PROTOC_INCLUDE=/usr/include && \
    python3 -m pip install -r requirements/build/rust.txt && \
    bash tools/build_rust.sh && \
    python3 -m pip cache purge

# vLLM-Ascend 0.34.0
RUN git clone --depth 1 --branch "test" "https://github.com/dengtianmin/vllm-ascend.git" /vllm-workspace/vllm-ascend

ARG MAX_JOBS
ARG CARGO_BUILD_JOBS
ENV SOC_VERSION=ascend910b1

RUN export VLLM_BATCH_INVARIANT=1 && \
    export COMPILE_CUSTOM_KERNELS=1 && \
    source /usr/local/Ascend/ascend-toolkit/set_env.sh && \
    if [ -f /usr/local/Ascend/nnal/atb/set_env.sh ]; then \
        source /usr/local/Ascend/nnal/atb/set_env.sh; \
    fi && \
    python3 -m pip install -e /vllm-workspace/vllm-ascend/ && \
    python3 -m pip cache purge

RUN source /usr/local/Ascend/ascend-toolkit/set_env.sh && \
    if [ -f /usr/local/Ascend/nnal/atb/set_env.sh ]; then \
        source /usr/local/Ascend/nnal/atb/set_env.sh; \
    fi && \
    TORCH_DEVICE_BACKEND_AUTOLOAD=0 mfcli kernel install --soc-version A2 --install-for-all && \
    python3 -m pip install --no-cache-dir --force-reinstall --no-deps \
        "flash-linear-attention-npu-a2==26.11.0.dev20261126" && \
    python3 -m pip cache purge

# xlite 0.2.0rc7
RUN git clone --depth 1 --branch "test" "https://atomgit.com/qq_43570675/GVirt.git" /vllm-workspace/GVirt

RUN source /usr/local/Ascend/ascend-toolkit/set_env.sh && \
    cd /vllm-workspace/GVirt/xlite && \
    python3 -m pip install --no-cache-dir -r requirements-build.txt && \
    SETUPTOOLS_SCM_PRETEND_VERSION="0.2.0rc7" \
    python3 -m pip install --no-cache-dir --no-build-isolation . && \
    python3 -m pip cache purge

ENV XLITE_SPARSE_MLA=1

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

# msboost 核隔离：affinity 示例 + 综合启动脚本
COPY ["affinity_vllm_tp8_4g.py", "/workdir/msboost/affinity_vllm_tp8_4g.py"]
COPY ["start.sh", "/workdir/msboost/start.sh"]
RUN chmod +x /workdir/msboost/affinity_vllm_tp8_4g.py /workdir/msboost/start.sh

ENTRYPOINT ["/workdir/msboost/start.sh"]
CMD ["up"]
