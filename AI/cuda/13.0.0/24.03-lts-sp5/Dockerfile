ARG BASE=openeuler/openeuler:24.03-lts-sp5
ARG VERSION=13.0.0
ARG DRIVER_VERSION=580.65.06

FROM $BASE AS builder
ARG TARGETARCH
ARG VERSION
ARG DRIVER_VERSION

RUN dnf install -y \
      wget \
      gcc gcc-c++ && \
    dnf clean all

RUN \
    if [ "${TARGETARCH}" = "arm64" ]; then \
        CUDA_TOOLKIT_URL="https://developer.download.nvidia.com/compute/cuda/${VERSION}/local_installers/cuda_${VERSION}_${DRIVER_VERSION}_linux_sbsa.run"; \
    elif [ "${TARGETARCH}" = "amd64" ]; then \
        CUDA_TOOLKIT_URL="https://developer.download.nvidia.com/compute/cuda/${VERSION}/local_installers/cuda_${VERSION}_${DRIVER_VERSION}_linux.run"; \
    else \
        echo "Unsupported architecture: ${TARGETARCH}" >&2; \
        exit 1; \
    fi && \
    wget --timeout=120 --tries=3 --waitretry=5 "${CUDA_TOOLKIT_URL}" -O /tmp/cuda-toolkit.run && \
    bash /tmp/cuda-toolkit.run --silent --toolkit && \
    rm -f /tmp/cuda-toolkit.run

FROM $BASE
RUN dnf install -y \
      gcc gcc-c++ && \
    dnf clean all

COPY --from=builder /usr/local/cuda-13.0 /usr/local/cuda-13.0

RUN ln -s /usr/local/cuda-13.0 /usr/local/cuda && \
    echo /usr/local/cuda-13.0/lib64 > /etc/ld.so.conf.d/cuda-13-0.conf && \
    ldconfig

ENV PATH=/usr/local/cuda/bin:$PATH
ENV LD_LIBRARY_PATH=/usr/local/cuda/lib64:$LD_LIBRARY_PATH
