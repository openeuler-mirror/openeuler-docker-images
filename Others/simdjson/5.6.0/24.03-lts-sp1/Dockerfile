ARG BASE=openeuler/openeuler:24.03-lts-sp1
FROM ${BASE} AS builder
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=5.6.0

RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

RUN dnf install -y \
      cmake gcc-c++ make \
      curl tar gzip \
    && dnf clean all \
    && rm -rf /var/cache/dnf

WORKDIR /opt

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o simdjson-${VERSION}.tar.gz \
      https://github.com/simdjson/simdjson/archive/refs/tags/v${VERSION}.tar.gz \
    && echo "c06a2f5a9d06affb1e6025203eb0b3fd7312ff7d69ab0cbd784cf1630a7b5c95  simdjson-${VERSION}.tar.gz" | sha256sum -c - \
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
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=5.6.0

RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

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
