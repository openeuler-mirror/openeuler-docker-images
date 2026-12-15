ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=v2026.12.14.00

RUN dnf install -y \
        git gcc gcc-c++ make cmake \
        flex bison libtool patch \
        openssl-devel libevent-devel boost-devel zlib-devel \
        double-conversion-devel glog-devel gflags-devel \
        lz4-devel LZMA-SDK-devel snappy-devel libsodium-devel \
        python3 && \
    dnf clean all

COPY aarch64.patch /tmp/aarch64.patch

RUN git clone -b ${VERSION} --depth 1 https://github.com/facebook/fbthrift.git /build && \
    cd /build && \
    mkdir -p /tmp/fbcode_builder_getdeps-ZbuildZtoolZfbcode_builder-root/downloads && \
    curl -fsSL -o /tmp/fbcode_builder_getdeps-ZbuildZtoolZfbcode_builder-root/downloads/libaio-libaio-0.3.113.tar.gz https://deb.debian.org/debian/pool/main/liba/libaio/libaio_0.3.113.orig.tar.gz && \
    patch -p1 < /tmp/aarch64.patch && \
    ./tool/fbcode_builder/getdeps.py --allow-system-packages --install-prefix /usr/local build --src-dir /build --no-tests fbthrift

ENV PATH=/usr/local/fbthrift/bin:$PATH
