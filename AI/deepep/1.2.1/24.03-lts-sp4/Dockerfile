ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG TARGETARCH
ARG VERSION=1.2.1
ARG CUDA_NVCC_VERSION=12.8.61
ARG CUDA_CUDART_VERSION=12.8.57
ARG CUDA_CCCL_VERSION=12.8.55
ARG TORCH_VERSION=2.9.1
ARG NVSHMEM_VERSION=3.3.20
ARG NUMPY_VERSION=2.2.6

RUN dnf install -y \
      gcc gcc-c++ make ninja-build \
      rdma-core-devel \
      python3 python3-devel python3-pip python3-setuptools python3-wheel \
      curl tar xz bzip2 ca-certificates && \
    dnf clean all

RUN set -eux; \
    if [ "${TARGETARCH}" = "arm64" ]; then \
      CUDA_ARCH=linux-sbsa; \
      NVCC_SHA=03f998e7d6c820479b18397276ac9067f4f757b0f94daec64454fdda373eb272; \
      CUDART_SHA=b94814dacc8e4e69c8909ac08ae9f8d6831c1a141358a6e9f60583481a49ae2b; \
      CCCL_SHA=efb22ef0514e88563a8df675ca5a4eaa23e269c5dfe8a5edc4da2aed26d65f18; \
    else \
      CUDA_ARCH=linux-x86_64; \
      NVCC_SHA=145f8779bd56bdfa214447e5cb1b3a206ec1b7398da460e257f2898fd8604c54; \
      CUDART_SHA=5bd3ac35ea8e8ab880e595d5054ee373abf6d9e53dcb8cef0a5c75358dbc0ae2; \
      CCCL_SHA=dce4f2e7720d4432ab0861ede2243f9cbd46bc675008932bc9dcdb871fc7d60b; \
    fi; \
    mkdir -p /usr/local/cuda; \
    curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 -o /tmp/cuda_nvcc.tar.xz \
      "https://developer.download.nvidia.com/compute/cuda/redist/cuda_nvcc/${CUDA_ARCH}/cuda_nvcc-${CUDA_ARCH}-${CUDA_NVCC_VERSION}-archive.tar.xz"; \
    echo "${NVCC_SHA}  /tmp/cuda_nvcc.tar.xz" | sha256sum -c -; \
    curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 -o /tmp/cuda_cudart.tar.xz \
      "https://developer.download.nvidia.com/compute/cuda/redist/cuda_cudart/${CUDA_ARCH}/cuda_cudart-${CUDA_ARCH}-${CUDA_CUDART_VERSION}-archive.tar.xz"; \
    echo "${CUDART_SHA}  /tmp/cuda_cudart.tar.xz" | sha256sum -c -; \
    curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 -o /tmp/cuda_cccl.tar.xz \
      "https://developer.download.nvidia.com/compute/cuda/redist/cuda_cccl/${CUDA_ARCH}/cuda_cccl-${CUDA_ARCH}-${CUDA_CCCL_VERSION}-archive.tar.xz"; \
    echo "${CCCL_SHA}  /tmp/cuda_cccl.tar.xz" | sha256sum -c -; \
    for archive in /tmp/cuda_nvcc.tar.xz /tmp/cuda_cudart.tar.xz /tmp/cuda_cccl.tar.xz; do \
      tar -xJf "${archive}" -C /usr/local/cuda --strip-components=1; \
      rm -f "${archive}"; \
    done; \
    ln -sfn lib /usr/local/cuda/lib64

ENV PATH=/usr/local/cuda/bin:${PATH} \
    CUDA_HOME=/usr/local/cuda

RUN python3 -m pip install --no-cache-dir --timeout 60 --retries 3 \
      --index-url https://download.pytorch.org/whl/cu128 \
      --extra-index-url https://pypi.org/simple \
      torch==${TORCH_VERSION} nvidia-nvshmem-cu12==${NVSHMEM_VERSION} && \
    python3 -m pip install --no-cache-dir --timeout 60 --retries 3 \
      numpy==${NUMPY_VERSION}

RUN NVIDIA_DIR="$(python3 -c 'import nvidia, os; print(os.path.dirname(nvidia.__file__))')" && \
    for d in "${NVIDIA_DIR}"/*/include; do \
      if [ -d "${d}" ]; then cp -rn "${d}"/. /usr/local/cuda/include/; fi; \
    done

RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o /tmp/deepep.tar.gz \
      "https://github.com/deepseek-ai/DeepEP/archive/refs/tags/v${VERSION}.tar.gz" && \
    mkdir -p /opt/deepep && \
    tar -xzf /tmp/deepep.tar.gz -C /opt/deepep --strip-components=1 && \
    rm -f /tmp/deepep.tar.gz && \
    cd /opt/deepep && \
    NVCC_PREPEND_FLAGS="-D__builtin_ia32_prefetch=__builtin_prefetch" python3 setup.py bdist_wheel && \
    mkdir -p /opt/wheels && \
    cp dist/*.whl /opt/wheels/

FROM ${BASE}

ARG VERSION=1.2.1
ARG TORCH_VERSION=2.9.1
ARG NVSHMEM_VERSION=3.3.20
ARG NUMPY_VERSION=2.2.6

LABEL author="openEuler CloudNative SIG" \
      description="DeepEP ${VERSION} expert-parallel communication library on openEuler"

RUN dnf install -y \
      python3 python3-pip \
      libgomp libibverbs librdmacm \
      ca-certificates && \
    dnf clean all

RUN python3 -m pip install --no-cache-dir --timeout 60 --retries 3 \
      --index-url https://download.pytorch.org/whl/cu128 \
      --extra-index-url https://pypi.org/simple \
      torch==${TORCH_VERSION} nvidia-nvshmem-cu12==${NVSHMEM_VERSION} && \
    python3 -m pip install --no-cache-dir --timeout 60 --retries 3 \
      numpy==${NUMPY_VERSION}

COPY --from=builder /opt/wheels /opt/wheels

RUN python3 -m pip install --no-cache-dir --timeout 60 --retries 3 --no-deps /opt/wheels/deep_ep-*.whl && \
    rm -rf /opt/wheels && \
    python3 -m pip cache purge


USER root
CMD ["/bin/bash"]
