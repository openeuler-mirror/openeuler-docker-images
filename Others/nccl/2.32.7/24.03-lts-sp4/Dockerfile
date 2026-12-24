ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=2.32.7
ARG CUDA_VERSION=13.0.0
ARG CUDA_DRIVER_VERSION=580.65.06
ARG TARGETARCH

RUN dnf install -y \
      gcc gcc-c++ make \
      python3 \
      curl ca-certificates \
    && dnf clean all

WORKDIR /opt/nccl

RUN case "${TARGETARCH}" in \
      amd64) \
        CUDA_URL="https://developer.download.nvidia.com/compute/cuda/${CUDA_VERSION}/local_installers/cuda_${CUDA_VERSION}_${CUDA_DRIVER_VERSION}_linux.run"; \
        CUDA_MD5="1029f86a4565d4a814d918a6e1c7de43" ;; \
      arm64) \
        CUDA_URL="https://developer.download.nvidia.com/compute/cuda/${CUDA_VERSION}/local_installers/cuda_${CUDA_VERSION}_${CUDA_DRIVER_VERSION}_linux_sbsa.run"; \
        CUDA_MD5="a9e6c6ef4b6452d48d980ae551dbb865" ;; \
      *) echo "Unsupported architecture: ${TARGETARCH}" >&2; exit 1 ;; \
    esac && \
    curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o /tmp/cuda.run "${CUDA_URL}" && \
    echo "${CUDA_MD5}  /tmp/cuda.run" | md5sum -c - && \
    sh /tmp/cuda.run --silent --toolkit && \
    rm -f /tmp/cuda.run

ENV PATH=/usr/local/cuda/bin:${PATH}

RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o nccl.tar.gz \
      https://github.com/nvidia/nccl/archive/refs/tags/v${VERSION}-1.tar.gz && \
    tar -zxf nccl.tar.gz && \
    NVCC_APPEND_FLAGS=-U__OPTIMIZE__ make -C nccl-${VERSION}-1 -j$(nproc) src.install \
      CUDA_HOME=/usr/local/cuda \
      PREFIX=/usr/local && \
    rm -rf nccl.tar.gz

FROM ${BASE}

ARG VERSION=2.32.7

RUN dnf install -y \
      gcc-c++ make \
      pkgconf \
    && dnf clean all

COPY --from=builder /usr/local/lib/ /usr/local/lib/
COPY --from=builder /usr/local/include/ /usr/local/include/
COPY --from=builder /usr/local/bin/ncclras /usr/local/bin/
COPY --from=builder /usr/local/bin/ncclparam /usr/local/bin/
COPY --from=builder /usr/local/cuda-13.0/include/ /usr/local/cuda/include/
COPY --from=builder /opt/nccl/nccl-${VERSION}-1/LICENSE.txt /usr/local/share/licenses/nccl/LICENSE.txt
COPY --from=builder /opt/nccl/nccl-${VERSION}-1/ThirdPartyNotices.txt /usr/local/share/licenses/nccl/ThirdPartyNotices.txt

RUN printf '/usr/local/lib\n' > /etc/ld.so.conf.d/nccl.conf && \
    ldconfig

ENV CUDA_HOME=/usr/local/cuda
ENV CPATH=/usr/local/cuda/include
ENV PKG_CONFIG_PATH=/usr/local/lib/pkgconfig

USER root

CMD ["bash"]
