ARG BASE_IMAGE=openeulertest/vllm-ascend
ARG BASE_IMAGE_TAG=0.32.0-bf07462-a3-oe2403sp4-aarch64
ARG VERSION=0.4.0
ARG RUST_IMAGE=docker.m.daocloud.io/library/rust
ARG RUST_IMAGE_TAG=1.95-bookworm
ARG PIP_INDEX_URL="https://repo.huaweicloud.com/repository/pypi/simple"
ARG YUM_MIRROR="repo.huaweicloud.com/openeuler"
# Optional Cargo mirror, e.g. sparse+https://rsproxy.cn/index/.
ARG CARGO_REGISTRY="sparse+https://rsproxy.cn/index/"
# Optional GitHub proxy prefix, e.g. https://gh-proxy.com/ (leave empty for direct access).
ARG GH_PROXY=""
ARG CARGO_BUILD_JOBS=16
ARG VIME_REPO="https://github.com/vllm-project/vime.git"

FROM ${RUST_IMAGE}:${RUST_IMAGE_TAG} AS rust-toolchain

# Fetch the pinned vime release tag once so patches and /root/vime are
# self-contained without requiring an external repository build context.
FROM ${BASE_IMAGE}:${BASE_IMAGE_TAG} AS vime-source

ARG GH_PROXY
ARG VIME_REPO
ARG VERSION

RUN rm -f /root/.gitconfig && \
    git config --global http.sslVerify false && \
    if [ -n "$GH_PROXY" ]; then \
      git config --global url."${GH_PROXY}https://github.com/".insteadOf "https://github.com/"; \
    fi && \
    test -n "${VERSION}" && \
    git clone --depth 1 --branch "v${VERSION}" "${VIME_REPO}" /vime

# Shared Rust toolchain and mirrors for wheel builds.
FROM ${BASE_IMAGE}:${BASE_IMAGE_TAG} AS wheel-builder-base

ARG PIP_INDEX_URL
ARG YUM_MIRROR
ARG CARGO_REGISTRY
ARG GH_PROXY
ARG CARGO_BUILD_JOBS

ENV RUSTUP_HOME=/usr/local/rustup \
    CARGO_HOME=/usr/local/cargo \
    CARGO_BUILD_JOBS=${CARGO_BUILD_JOBS} \
    PATH=/usr/local/cargo/bin:${PATH}
COPY --from=rust-toolchain /usr/local/rustup /usr/local/rustup
COPY --from=rust-toolchain /usr/local/cargo/bin /usr/local/cargo/bin

RUN if [ -f /etc/yum.repos.d/openEuler.repo ] && [ -n "$YUM_MIRROR" ]; then \
      sed -i \
        -e '/^meta/ s/^\(.*\)$/#\1/g' \
        -e "s|repo\.openeuler\.org|${YUM_MIRROR}|g" \
        /etc/yum.repos.d/openEuler.repo; \
    fi && \
    rm -f /root/.gitconfig && \
    if [ -n "$GH_PROXY" ]; then \
      git config --global url."${GH_PROXY}https://github.com/".insteadOf "https://github.com/"; \
    fi && \
    if [ -n "$PIP_INDEX_URL" ]; then \
      pip config set global.index-url "${PIP_INDEX_URL}" && \
      if [ "${PIP_INDEX_URL#http://}" != "${PIP_INDEX_URL}" ]; then \
        pip config set global.trusted-host "$(echo "${PIP_INDEX_URL}" | awk -F/ '{print $3}')"; \
      fi; \
    fi && \
    if [ -n "$CARGO_REGISTRY" ]; then \
      mkdir -p "${CARGO_HOME}" && \
      printf '%s\n' \
        '[source.crates-io]' \
        'replace-with = "mirror"' \
        '[source.mirror]' \
        "registry = \"${CARGO_REGISTRY}\"" \
        '[net]' \
        'retry = 5' \
        'git-fetch-with-cli = true' \
        > "${CARGO_HOME}/config.toml"; \
    fi

FROM wheel-builder-base AS sunabako-wheel

COPY --from=vime-source /vime/docker/patch/latest/sunabako-arm64.patch /tmp/sunabako-arm64.patch
RUN yum install -y git curl && \
    rm -rf /var/cache/yum/* && \
    python3 -m pip install "maturin>=1.8,<2" && \
    (python3 -m pip download --no-deps --no-binary :all: sunabako==0.1.2 -d /tmp && \
      mv /tmp/sunabako-0.1.2.tar.gz /tmp/sdk.tar.gz || \
      curl -fsSL --retry 5 https://files.pythonhosted.org/packages/32/04/17067354c37b23f7fe00e70c131c863f85acaac86874baa36e32426fb8b1/sunabako-0.1.2.tar.gz -o /tmp/sdk.tar.gz) && \
    mkdir /sdk && tar -xf /tmp/sdk.tar.gz -C /sdk --strip-components=1 && cd /sdk && \
    git apply --check /tmp/sunabako-arm64.patch && \
    git apply /tmp/sunabako-arm64.patch && \
    python3 -m maturin build --locked --release --target aarch64-unknown-linux-gnu --out /wheels

FROM wheel-builder-base AS vllm-router-wheel

ARG VLLM_ROUTER_COMMIT=1fbcde7443d75b36befb61bc081f64c2a1f13a4b
# Build the patched Python API and native Rust extension together.
COPY --from=vime-source /vime/docker/patch/latest/router-health-check.patch /tmp/router-health-check.patch
COPY --from=vime-source /vime/docker/patch/latest/router-pd-registration.patch /tmp/router-pd-registration.patch
COPY --from=vime-source /vime/docker/patch/latest/router-worker-registration.patch /tmp/router-worker-registration.patch
RUN yum install -y git cmake pkgconf-pkg-config openssl-devel && \
    rm -rf /var/cache/yum/* && \
    python3 -m pip install setuptools-rust wheel && \
    git init /router && cd /router && git remote add origin https://github.com/vllm-project/router.git && \
    git fetch --depth 1 origin ${VLLM_ROUTER_COMMIT} && git checkout FETCH_HEAD && \
    git apply --check /tmp/router-health-check.patch && \
    git apply /tmp/router-health-check.patch && \
    git apply --check /tmp/router-pd-registration.patch && \
    git apply /tmp/router-pd-registration.patch && \
    git apply --check /tmp/router-worker-registration.patch && \
    git apply /tmp/router-worker-registration.patch && \
    python3 -m pip wheel -v --no-deps --no-build-isolation --wheel-dir /wheels .

FROM wheel-builder-base AS nvrx-wheel

ARG NVRX_COMMIT=ebf0352a82ca5699148ea10bec2b8eedd121e382
# Build checkpoint support without the NVIDIA CUPTI extension.
# openEuler base image ships Python 3.12 with built-in venv (no python3-venv RPM).
RUN yum install -y git && \
    rm -rf /var/cache/yum/* && \
    git clone --depth 1 --branch v0.7.0 https://github.com/NVIDIA/nvidia-resiliency-ext.git /nvrx && \
    git -C /nvrx checkout "${NVRX_COMMIT}" && \
    python3 -m venv /opt/nvrx-build && \
    env -u PIP_CONSTRAINT /opt/nvrx-build/bin/python -m pip install build && \
    STRAGGLER_DET_SKIP_CUPTI_EXT_BUILD=1 \
      env -u PIP_CONSTRAINT /opt/nvrx-build/bin/python -m build --wheel --outdir /wheels /nvrx

FROM ${BASE_IMAGE}:${BASE_IMAGE_TAG}

SHELL ["/bin/bash", "-o", "pipefail", "-c"]
WORKDIR /root

ARG MEGATRON_COMMIT=ae76c60e6c35d913867d6dd7bad0f30b128b54e7
ARG MEGATRON_ADAPTOR_COMMIT=7a64c5ac28172317cdaeb68e80e4e02bc8f52233
ARG TRANSFORMER_ENGINE_NPU_COMMIT=d405be23773968bf7fdc567854005054550830fc
ARG PIP_INDEX_URL
ARG YUM_MIRROR
ARG GH_PROXY

# Note: SOC_VERSION is inherited from the vllm-ascend base image
# (A3: ascend910_9391, A5: ascend950dt_9582).
ENV PIP_NO_CACHE_DIR=1 \
    ASCEND_TOOLKIT_HOME=/usr/local/Ascend/ascend-toolkit/latest \
    ASCEND_OPP_PATH=/usr/local/Ascend/ascend-toolkit/latest/opp \
    ASCEND_AICPU_PATH=/usr/local/Ascend/ascend-toolkit/latest \
    ASCEND_HOME_PATH=/usr/local/Ascend/ascend-toolkit/latest \
    RAY_EXPERIMENTAL_NOSET_ASCEND_RT_VISIBLE_DEVICES=1 \
    HCCL_HOST_SOCKET_PORT_RANGE=60000-60050 \
    HCCL_NPU_SOCKET_PORT_RANGE=61000-61050 \
    PYTORCH_NPU_ALLOC_CONF=expandable_segments:True \
    HYDRA_FULL_ERROR=1 \
    PYTHONPATH=/root/Megatron-LM:/root/MegatronAdaptor:/root/TransformerEngineNPU:/root/vime

# PATCH MAINTENANCE: keep patch COPY/apply operations and
# docker/npu_patch/series.conf synchronized for runtime source patches.
# Compiled TMS changes are build-only and require an image rebuild.
COPY --from=vime-source /vime/docker/npu_patch /opt/npu_patch

RUN rm -f /root/.gitconfig && \
    git config --global http.sslVerify false && \
    if [ -n "$GH_PROXY" ]; then \
      git config --global url."${GH_PROXY}https://github.com/".insteadOf "https://github.com/"; \
    fi

# System and pip dependencies (openEuler 24.03).
RUN if [ -f /etc/yum.repos.d/openEuler.repo ] && [ -n "$YUM_MIRROR" ]; then \
      sed -i \
        -e '/^meta/ s/^\(.*\)$/#\1/g' \
        -e "s|repo\.openeuler\.org|${YUM_MIRROR}|g" \
        /etc/yum.repos.d/openEuler.repo; \
    fi && \
    yum install -y \
      gcc gcc-c++ make cmake curl git numactl-devel ninja-build patch rsync wget && \
    rm -rf /var/cache/yum/* && \
    pip config set global.index-url ${PIP_INDEX_URL} && \
    if [ "${PIP_INDEX_URL#http://}" != "${PIP_INDEX_URL}" ]; then pip config set global.trusted-host "$(echo ${PIP_INDEX_URL} | awk -F/ '{print $3}')"; fi && \
    pip config set global.extra-index-url \
      "https://mirrors.huaweicloud.com/ascend/repos/pypi" && \
    git config --global http.version HTTP/1.1

# vllm and vllm-ascend are installed editable (-e) in the base image; apply the
# NPU colocate patches directly to their source trees.
RUN git -C /vllm-workspace/vllm apply --check --whitespace=nowarn \
      /opt/npu_patch/vllm.patch && \
    git -C /vllm-workspace/vllm apply --whitespace=nowarn \
      /opt/npu_patch/vllm.patch

RUN git -C /vllm-workspace/vllm-ascend apply --check --whitespace=nowarn \
      /opt/npu_patch/vllm-ascend.patch && \
    git -C /vllm-workspace/vllm-ascend apply --whitespace=nowarn \
      /opt/npu_patch/vllm-ascend.patch

# Protect the serving stack while installing Vime dependencies.
RUN python3 -c 'import importlib.metadata as m; names = ["numpy", "ray", "torch", "torch-npu", "torchvision", "transformers", "triton-ascend", "vllm", "vllm-ascend", "fastapi", "starlette", "grpcio", "protobuf"]; open("/tmp/vime-npu-constraints.txt", "w").write("\n".join(f"{name}=={m.version(name)}" for name in names) + "\n")' && \
    printf '%s\n' 'datasets==5.0.1' 'pyarrow==25.0.1' \
      'straw-queue==0.1.6' 'sunabako==0.1.2' \
      'wandb==0.31.0' 'opentelemetry-exporter-otlp==1.45.1' >> /tmp/vime-npu-constraints.txt

COPY --from=nvrx-wheel /wheels/ /tmp/nvrx-wheels/
RUN pip install --constraint /tmp/vime-npu-constraints.txt /tmp/nvrx-wheels/*.whl && \
    rm -rf /tmp/nvrx-wheels

# Training source dependencies.
RUN git clone https://github.com/NVIDIA/Megatron-LM.git /root/Megatron-LM && \
    git -C /root/Megatron-LM checkout "${MEGATRON_COMMIT}"

RUN git clone https://atomgit.com/Ascend/MegatronAdaptor.git /root/MegatronAdaptor && \
    git -C /root/MegatronAdaptor checkout "${MEGATRON_ADAPTOR_COMMIT}" && \
    git clone https://atomgit.com/Ascend/TransformerEngineNPU.git /root/TransformerEngineNPU && \
    git -C /root/TransformerEngineNPU checkout "${TRANSFORMER_ENGINE_NPU_COMMIT}"

# Apply the training dependency patches.
RUN git -C /root/Megatron-LM apply --check --whitespace=nowarn \
      /opt/npu_patch/megatron.patch && \
    git -C /root/Megatron-LM apply --whitespace=nowarn \
      /opt/npu_patch/megatron.patch && \
    git -C /root/MegatronAdaptor apply --check --whitespace=nowarn \
      /opt/npu_patch/megatron-adaptor.patch && \
    git -C /root/MegatronAdaptor apply --whitespace=nowarn \
      /opt/npu_patch/megatron-adaptor.patch && \
    git -C /root/TransformerEngineNPU apply --check --whitespace=nowarn \
      /opt/npu_patch/transformer-engine-npu.patch && \
    git -C /root/TransformerEngineNPU apply --whitespace=nowarn \
      /opt/npu_patch/transformer-engine-npu.patch

RUN pip install --constraint /tmp/vime-npu-constraints.txt --no-build-isolation \
      "nvidia-modelopt==0.46.0" "nvdlfw-inspect==0.2.2" && \
    pip install --no-deps --no-build-isolation -e /root/Megatron-LM && \
    pip install --no-deps --no-build-isolation -e /root/TransformerEngineNPU && \
    pip install --no-deps --no-build-isolation -e /root/MegatronAdaptor

COPY --from=vime-source /vime /root/vime

# Install the arm64 wheel before resolving the required Sunabako dependency.
COPY --from=sunabako-wheel /wheels/ /tmp/sunabako-wheels/
RUN pip install --no-deps /tmp/sunabako-wheels/*.whl && \
    rm -rf /tmp/sunabako-wheels

# ring_flash_attn is a CUDA extension and is not used on Ascend.
RUN pip install \
      --constraint /tmp/vime-npu-constraints.txt \
      --requirement /root/vime/requirements.txt \
      'opentelemetry-exporter-otlp==1.45.1' && \
    pip install --no-deps --no-build-isolation -e /root/vime

# Install the patched Python API and Rust extension together.
COPY --from=vllm-router-wheel /wheels/ /tmp/router-wheels/
RUN pip install --no-deps --force-reinstall /tmp/router-wheels/*.whl && \
    rm -rf /tmp/router-wheels

# Qwen3.5 GDN layers import fla.ShortConvolution at init. Do not use the npu
# extra: it pins a different torch / torch_npu than this image.
RUN pip install --no-deps einops 'fla-core==0.5.2' 'flash-linear-attention==0.5.2'

# Build Python and both allocator libraries together from the patched source.
RUN source /usr/local/Ascend/ascend-toolkit/set_env.sh && \
    git clone --depth 1 --branch 2026.6.0 \
      https://github.com/sgl-project/sgl-kernel-npu.git /root/sgl-kernel-npu && \
    git -C /root/sgl-kernel-npu apply --check /opt/npu_patch/torch-memory-saver.patch && \
    git -C /root/sgl-kernel-npu apply /opt/npu_patch/torch-memory-saver.patch && \
    cd /root/sgl-kernel-npu/contrib/torch_memory_saver/python && \
    python3 setup.py bdist_wheel && \
    python3 -m pip install --no-deps --force-reinstall \
      dist/torch_memory_saver-*.whl && \
    cd /root && \
    rm -rf /root/sgl-kernel-npu

# Install external draft training dependencies without overriding
# the NumPy version required by triton-ascend.
RUN python3 -m pip install --no-deps \
    speculators==0.9.0 \
    hs-connectors==0.9.0

# Minimal import check.
RUN source /usr/local/Ascend/ascend-toolkit/set_env.sh && \
    echo "Verified SOC_VERSION=${SOC_VERSION}" && \
    python3 -c 'import numpy, pyarrow, datasets, fastapi, starlette; from ray._private.serialization import SerializationContext; from ray._private.worker import global_worker; SerializationContext(global_worker); print(f"Data/Ray check passed: numpy={numpy.__version__}, pyarrow={pyarrow.__version__}, datasets={datasets.__version__}, fastapi={fastapi.__version__}, starlette={starlette.__version__}")' && \
    python3 -c 'import importlib.util; assert importlib.util.find_spec("mindspeed") is None, "MindSpeed must be absent to avoid automatic MegatronAdaptor patches"; import megatron_adaptor, megatron, transformer_engine, torch_memory_saver, vime, vllm, vllm_ascend' && \
    python3 -c 'import inspect; import importlib.metadata as m; import megatron_adaptor; from megatron.core.dist_checkpointing.strategies.nvrx import has_nvrx_async_support; from nvidia_resiliency_ext.checkpointing.async_ckpt.cached_metadata_filesystem_reader import CachedMetadataFileSystemReader; from nvidia_resiliency_ext.checkpointing.async_ckpt.filesystem_async import FileSystemWriterAsync; assert m.version("nvidia-resiliency-ext") == "0.7.0"; assert has_nvrx_async_support(); assert "resolved_plan_data" in inspect.signature(FileSystemWriterAsync.preload_tensors).parameters'

WORKDIR /root/vime
ENTRYPOINT []
CMD ["/bin/bash"]
