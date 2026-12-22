ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=1.6.0
ARG UCX_VERSION=1.23.0

RUN dnf install -y \
      gcc gcc-c++ make cmake \
      meson ninja-build pkgconf \
      python3-devel pybind11-devel \
      curl tar gzip unzip patch git \
      numactl-devel rdma-core-devel \
      libaio-devel liburing-devel && \
    dnf clean all

RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o /tmp/ucx-${UCX_VERSION}.tar.gz \
      https://github.com/openucx/ucx/releases/download/v${UCX_VERSION}/ucx-${UCX_VERSION}.tar.gz && \
    echo "a4e354935de55083a7c52a81ee245bd439af96d216362dbf9c996970fc2230ce  /tmp/ucx-${UCX_VERSION}.tar.gz" | sha256sum -c - && \
    mkdir -p /build/ucx && \
    tar -xzf /tmp/ucx-${UCX_VERSION}.tar.gz -C /build/ucx --strip-components=1 && \
    rm -f /tmp/ucx-${UCX_VERSION}.tar.gz && \
    cd /build/ucx && \
    ./configure \
      --prefix=/usr/local \
      --enable-shared \
      --disable-static \
      --disable-doxygen-doc \
      --enable-optimizations \
      --without-avx \
      --enable-cma \
      --enable-devel-headers \
      --with-verbs \
      --with-dm \
      --without-gdrcopy \
      --enable-mt && \
    make -j$(nproc) && \
    make install-strip && \
    ldconfig

RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o /tmp/nixl-${VERSION}.tar.gz \
      https://github.com/ai-dynamo/nixl/archive/refs/tags/v${VERSION}.tar.gz && \
    mkdir -p /build/nixl && \
    tar -xzf /tmp/nixl-${VERSION}.tar.gz -C /build/nixl --strip-components=1 && \
    rm -f /tmp/nixl-${VERSION}.tar.gz

WORKDIR /build/nixl

RUN meson setup build \
      --prefix=/usr \
      --buildtype=release \
      -Ducx_path=/usr/local \
      -Ddisable_plugins=LIBFABRIC \
      -Drust=false \
      -Dbuild_docs=false \
      -Dcpp_args=-Wno-error=restrict && \
    ninja -C build && \
    DESTDIR=/install meson install -C build

RUN SITE=$(python3 -c "import sys; print(next(p for p in sys.path if p.startswith('/usr/') and p.endswith('site-packages')))") && \
    cp -a src/bindings/python/nixl-meta/nixl /install${SITE}/ && \
    cp -a src/bindings/python/nixl-meta/nixl_ep /install${SITE}/ && \
    cp src/bindings/python/nixl-meta/nixl_meta_utils.py /install${SITE}/ && \
    mkdir -p /install${SITE}/nixl-${VERSION}.dist-info /install${SITE}/nixl_cu12-${VERSION}.dist-info && \
    printf 'Metadata-Version: 2.1\nName: nixl\nVersion: %s\nRequires-Python: >=3.10\n' "${VERSION}" > /install${SITE}/nixl-${VERSION}.dist-info/METADATA && \
    printf 'Metadata-Version: 2.1\nName: nixl-cu12\nVersion: %s\nRequires-Python: >=3.10\n' "${VERSION}" > /install${SITE}/nixl_cu12-${VERSION}.dist-info/METADATA

FROM ${BASE}

ARG VERSION=1.6.0

LABEL author="openEuler CloudNative SIG" description="NVIDIA Inference Xfer Library (NIXL)"

RUN dnf install -y \
      libaio liburing \
      libibverbs librdmacm numactl-libs \
      python3-numpy && \
    dnf clean all

COPY --from=builder /install/usr /usr
COPY --from=builder /usr/local /usr/local

RUN echo "/usr/local/lib" > /etc/ld.so.conf.d/ucx.conf && \
    ldconfig

WORKDIR /workspace

USER root

CMD ["python3"]
