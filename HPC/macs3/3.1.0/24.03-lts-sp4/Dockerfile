ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=3.1.0
ARG TAG=v${VERSION}

RUN dnf install -y \
      gcc gcc-c++ make patch \
      python3 python3-devel python3-pip \
      zlib-devel \
      curl tar gzip ca-certificates && \
    dnf clean all

RUN python3 -m venv /opt/venv && \
    /opt/venv/bin/pip install --no-cache-dir -i https://mirrors.aliyun.com/pypi/simple \
      setuptools==80.9.0 wheel==0.45.1 Cython==3.0.12 numpy==1.26.4 && \
    /opt/venv/bin/pip install --no-cache-dir -i https://mirrors.aliyun.com/pypi/simple \
      scipy==1.13.1 pandas==2.2.2 scikit-learn==1.4.2 \
      hmmlearn==0.3.3 anndata==0.10.9 h5py==3.12.1

COPY python311.patch /tmp/python311.patch

RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o /tmp/macs3-${VERSION}.tar.gz \
      https://github.com/macs3-project/MACS/archive/refs/tags/${TAG}.tar.gz && \
    curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o /tmp/simde.tar.gz \
      https://github.com/simd-everywhere/simde-no-tests/archive/8cd136a43bae7ab9b82316179b9cef8887726778.tar.gz && \
    mkdir -p /build/MACS/MACS3/fermi-lite/lib && \
    tar -xzf /tmp/macs3-${VERSION}.tar.gz -C /build/MACS --strip-components=1 && \
    tar -xzf /tmp/simde.tar.gz -C /build/MACS/MACS3/fermi-lite/lib --strip-components=1 && \
    cd /build/MACS && \
    patch -Np1 < /tmp/python311.patch && \
    /opt/venv/bin/pip install --no-cache-dir --no-build-isolation --no-deps . && \
    rm -rf /build/MACS /tmp/macs3-${VERSION}.tar.gz /tmp/simde.tar.gz /tmp/python311.patch

FROM ${BASE}

RUN dnf install -y \
      python3 \
      zlib libgomp && \
    dnf clean all

COPY --from=builder /opt/venv /opt/venv

ENV PATH=/opt/venv/bin:${PATH} \
    VIRTUAL_ENV=/opt/venv \
    LANG=C.UTF-8 \
    LC_ALL=C.UTF-8

WORKDIR /workspace

USER root

CMD ["/bin/bash"]
