ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=5.5.0

RUN dnf install -y \
      cmake gcc-c++ make \
      curl tar gzip \
    && dnf clean all \
    && rm -rf /var/cache/dnf

WORKDIR /opt

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o simdjson-${VERSION}.tar.gz \
      https://github.com/simdjson/simdjson/archive/refs/tags/v${VERSION}.tar.gz \
    && echo "303efabe8349b54ff0cb01e2b90d95a5df818680aaa203961d71b0d99a4673ea  simdjson-${VERSION}.tar.gz" | sha256sum -c - \
    && tar -zxf simdjson-${VERSION}.tar.gz \
    && rm simdjson-${VERSION}.tar.gz

WORKDIR /opt/simdjson-${VERSION}

RUN cmake -S . -B build \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_INSTALL_PREFIX=/usr \
      -DBUILD_SHARED_LIBS=ON \
      -DSIMDJSON_BUILD_STATIC_LIB=ON \
      -DSIMDJSON_BUILD_TOOLS=ON \
      -DSIMDJSON_DEVELOPER_MODE=OFF \
      -DSIMDJSON_INSTALL=ON \
    && cmake --build build -j$(nproc) \
    && DESTDIR=/opt/stage cmake --install build \
    && mkdir -p /opt/stage/usr/share/licenses/simdjson \
    && cp LICENSE LICENSE-MIT /opt/stage/usr/share/licenses/simdjson/

FROM ${BASE}

ARG VERSION=5.5.0

RUN dnf install -y \
      gcc-c++ make \
      pkgconf-pkg-config \
    && dnf clean all \
    && rm -rf /var/cache/dnf

COPY --from=builder /opt/stage/usr/ /usr/

RUN ldconfig

ENV VERSION=${VERSION}

USER root

CMD ["bash"]
