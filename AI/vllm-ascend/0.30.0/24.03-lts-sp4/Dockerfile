FROM quay.io/ascend/cann:9.2.1-a3-openeuler24.03-py3.12
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

WORKDIR /workspace

SHELL ["/bin/bash", "-c"]

RUN yum install -y git vim wget curl protobuf protobuf-compiler protobuf-devel net-tools gcc gcc-c++ make cmake numactl numactl-devel libibverbs-devel hiredis-devel clang patch && \
    rm -rf /var/cache/yum/*

ARG PIP_INDEX_URL="https://repo.huaweicloud.com/repository/pypi/simple"
ARG PIP_TRUSTED_HOST=""

RUN python3 -m pip install 'modelscope<1.38' 'ray>=2.47.1,<=2.48.0' 'protobuf>3.20.0' && \
    python3 -m pip cache purge

ARG VLLM_REPO="https://github.com/vllm-project/vllm.git"
ARG VLLM_COMMIT="ced6857afa0ea7b2e3f0846a62e1394e90f15607"
RUN git init /vllm-workspace/vllm && \
    git -C /vllm-workspace/vllm fetch --depth 1 "$VLLM_REPO" "$VLLM_COMMIT" && \
    git -C /vllm-workspace/vllm checkout FETCH_HEAD && \
    test "$(git -C /vllm-workspace/vllm rev-parse HEAD)" = "${VLLM_COMMIT}"

ARG PYTORCH_INDEX_URL="https://mirror.nju.edu.cn/pytorch/whl/cpu/"
RUN VLLM_TARGET_DEVICE="empty" python3 -m pip install -e /vllm-workspace/vllm/[audio] --extra-index-url ${PYTORCH_INDEX_URL} && \
    python3 -m pip uninstall -y triton && \
    python3 -m pip cache purge

ARG SOC_VERSION="ascend910_9391"
ENV SOC_VERSION=$SOC_VERSION \
    TASK_QUEUE_ENABLE=1 \
    OMP_NUM_THREADS=1
ARG VLLM_ASCEND_REPO="https://github.com/vllm-project/vllm-ascend.git"
ARG VLLM_ASCEND_TAG="v0.30.0"
ARG VLLM_ASCEND_COMMIT="c09d3e20b9c45c80b34ae3781440d90904a44023"
# Build context is the image directory here, not a vllm-ascend checkout, so
# fetch the source explicitly and verify the tag still points at the pin.
RUN git clone --depth 1 --branch "$VLLM_ASCEND_TAG" "$VLLM_ASCEND_REPO" /vllm-workspace/vllm-ascend && \
    test "$(git -C /vllm-workspace/vllm-ascend rev-parse HEAD)" = "${VLLM_ASCEND_COMMIT}"

ARG ASCEND_INDEX_URL="https://mirrors.huaweicloud.com/ascend/repos/pypi"
ARG COMPILE_CUSTOM_KERNELS=1
RUN export PIP_EXTRA_INDEX_URL="${ASCEND_INDEX_URL}" \
           PIP_INDEX_URL="${PIP_INDEX_URL}" \
           PIP_TRUSTED_HOST="${PIP_TRUSTED_HOST}" && \
    export VLLM_BATCH_INVARIANT=1 && \
    source /usr/local/Ascend/ascend-toolkit/set_env.sh && \
    source /usr/local/Ascend/nnal/atb/set_env.sh && \
    python3 -m pip install -e /vllm-workspace/vllm-ascend/ --extra-index-url ${PYTORCH_INDEX_URL} && \
    python3 -m pip install concurrent-log-handler && \
    python3 -m pip cache purge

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
    rm -f /tmp/rustup-init.sh && \
    cd /vllm-workspace/vllm && \
    export PROTOC_INCLUDE=/usr/include && \
    python3 -m pip install setuptools-rust && \
    ./build_rust.sh

RUN echo "export LD_LIBRARY_PATH=$LD_LIBRARY_PATH:/usr/local/lib" >> ~/.bashrc

# triton-ascend, memfabric-hybrid and memcache-hybrid are pulled in as pinned
# dependencies of vllm-ascend (requirements.txt) from the Ascend PyPI mirror
# during its pip install above; no manual wheel install is needed here.
ARG TARGETPLATFORM
ARG FLA_VERSION="26.9.1"
ARG MOONCAKE_OBS_PREFIX="https://mindie.obs.cn-north-4.myhuaweicloud.com/buildtools/docker_images_tools/Mooncake/v0.3.14.rc1"
RUN case "${TARGETPLATFORM:-$(uname -m)}" in \
        "linux/amd64"|"x86_64") \
            MOONCAKE_WHL="mooncake_transfer_engine-0.3.13-cp312-cp312-manylinux_2_35_x86_64.whl"; \
            FLA_WHL="flash_linear_attention_npu_a3-${FLA_VERSION}-py3-none-manylinux_2_34_x86_64.whl"; \
            FLA_SHA256="18b8c9d54eadbefb264fd5989577e3bbdb6f2e5cfc8d60d86a0887f2d8a2f26a" ;; \
        "linux/arm64"|"aarch64") \
            MOONCAKE_WHL="mooncake_transfer_engine-0.3.13-cp312-cp312-manylinux_2_35_aarch64.whl"; \
            FLA_WHL="flash_linear_attention_npu_a3-${FLA_VERSION}-py3-none-manylinux_2_34_aarch64.whl"; \
            FLA_SHA256="0e0febfe0b524df54c02dead985b787cf51f276ef904e4c2f88c5d43707a370b" ;; \
        *) echo "Unsupported platform: ${TARGETPLATFORM:-$(uname -m)}" && exit 1 ;; \
    esac && \
    source /usr/local/Ascend/ascend-toolkit/set_env.sh && \
    wget -q --no-check-certificate "${MOONCAKE_OBS_PREFIX}/${MOONCAKE_WHL}" -P /tmp && \
    python3 -m pip install /tmp/${MOONCAKE_WHL} --force-reinstall --no-deps && \
    case "${SOC_VERSION:-}" in \
        ascend950dt_9582) TORCH_DEVICE_BACKEND_AUTOLOAD=0 mfcli kernel install --soc-version A5 ;; \
        ascend910_9391) TORCH_DEVICE_BACKEND_AUTOLOAD=0 mfcli kernel install --soc-version A3 ;; \
        ascend910b1) TORCH_DEVICE_BACKEND_AUTOLOAD=0 mfcli kernel install --soc-version A2 ;; \
    esac && \
    URL="https://mirrors.huaweicloud.com/ascend/repos/pypi/flash-linear-attention-npu-a3/${FLA_WHL}" && \
    if [[ -n "${GIT_PROXY}" ]]; then \
      wget --quiet --proxy="${GIT_PROXY}" "${URL}" -O "/tmp/${FLA_WHL}"; \
    else \
      wget --quiet "${URL}" -O "/tmp/${FLA_WHL}"; \
    fi && \
    echo "${FLA_SHA256}  /tmp/${FLA_WHL}" | sha256sum --check && \
    python3 -m pip install --force-reinstall --no-deps "/tmp/${FLA_WHL}"

CMD ["/bin/bash"]
