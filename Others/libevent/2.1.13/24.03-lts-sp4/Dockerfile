ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder
ARG VERSION=2.1.13
RUN dnf install -y \
      gcc make cmake \
      openssl-devel \
      curl tar gzip && \
    dnf clean all && \
    rm -rf /var/cache/dnf
WORKDIR /opt
RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o libevent-${VERSION}-stable.tar.gz \
      https://github.com/libevent/libevent/releases/download/release-${VERSION}-stable/libevent-${VERSION}-stable.tar.gz && \
    echo "f7e9383b8c0baa81b687e5b5eecc01beefaf1b19b64151d95ed61647fe7a315c  libevent-${VERSION}-stable.tar.gz" | sha256sum -c - && \
    tar -xzf libevent-${VERSION}-stable.tar.gz && \
    cmake -S libevent-${VERSION}-stable -B build \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_INSTALL_PREFIX=/usr \
      -DEVENT__DISABLE_TESTS=ON \
      -DEVENT__DISABLE_SAMPLES=ON \
      -DEVENT__DISABLE_BENCHMARK=ON && \
    cmake --build build -j$(nproc) && \
    DESTDIR=/opt/install cmake --install build

FROM ${BASE}
ENV PKG_CONFIG_PATH=/usr/lib/pkgconfig
RUN dnf install -y \
      gcc make pkg-config \
      openssl-devel && \
    dnf clean all && \
    rm -rf /var/cache/dnf
COPY --from=builder /opt/install/usr/ /usr/
RUN echo "/usr/lib" > /etc/ld.so.conf.d/libevent.conf && ldconfig
CMD ["bash"]
