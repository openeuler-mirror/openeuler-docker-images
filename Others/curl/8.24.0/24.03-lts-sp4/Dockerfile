ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder
ARG VERSION=8.24.0

RUN dnf install -y \
      gcc make perl \
      openssl-devel zlib-devel \
    && dnf clean all

WORKDIR /build

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o curl-${VERSION}.tar.gz \
      https://github.com/curl/curl/releases/download/curl-$(echo "${VERSION}" | tr '.' '_')/curl-${VERSION}.tar.gz \
    && echo "879678355aba249bff88332d297dae28c606dbd435720faa52d166c2abf15ef4  curl-${VERSION}.tar.gz" | sha256sum -c - \
    && tar -zxf curl-${VERSION}.tar.gz \
    && rm curl-${VERSION}.tar.gz

WORKDIR /build/curl-${VERSION}

RUN ./configure \
      --prefix=/usr \
      --with-openssl \
      --with-ca-bundle=/etc/pki/tls/certs/ca-bundle.crt \
      --without-libpsl \
      --disable-shared \
      --enable-static \
    && make -j"$(nproc)" \
    && make install DESTDIR=/install \
    && mkdir -p /install/usr/share/licenses/curl \
    && cp COPYING /install/usr/share/licenses/curl/COPYING

FROM ${BASE}
ARG VERSION=8.24.0

RUN dnf install -y \
      ca-certificates openssl-libs zlib \
    && dnf clean all

COPY --from=builder /install/usr/bin/curl /usr/bin/curl
COPY --from=builder /install/usr/share/licenses/curl /usr/share/licenses/curl

USER root

CMD ["curl", "--help"]
