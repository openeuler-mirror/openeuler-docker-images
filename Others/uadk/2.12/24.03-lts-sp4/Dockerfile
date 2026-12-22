ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder
ARG VERSION=2.12

RUN dnf install -y \
      gcc make autoconf automake libtool pkgconf-pkg-config \
      numactl-devel zlib-devel \
    && dnf clean all \
    && rm -rf /var/cache/dnf

WORKDIR /opt

RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o uadk.tar.gz https://github.com/Linaro/uadk/archive/refs/tags/v${VERSION}.tar.gz && \
    tar -xzf uadk.tar.gz && \
    rm -f uadk.tar.gz

WORKDIR /opt/uadk-${VERSION}

RUN ./autogen.sh && \
    ./configure --prefix=/usr/local && \
    make -j$(nproc) && \
    make install

FROM ${BASE}
ARG VERSION=2.12

RUN dnf install -y \
      numactl-libs zlib \
    && dnf clean all \
    && rm -rf /var/cache/dnf

COPY --from=builder /usr/local/ /usr/local/

RUN echo /usr/local/lib > /etc/ld.so.conf.d/uadk.conf && \
    ldconfig

ENV PKG_CONFIG_PATH=/usr/local/lib/pkgconfig \
    LD_LIBRARY_PATH=/usr/local/lib

USER root

CMD ["bash"]
