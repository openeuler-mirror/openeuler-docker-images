ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=2.5.104

RUN dnf install -y \
      gcc gcc-c++ make cmake \
      libcurl-devel zlib-devel openblas-devel \
      curl ca-certificates && \
    dnf clean all && \
    rm -rf /var/cache/dnf

RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o /tmp/hyphy-${VERSION}.tar.gz \
      https://github.com/veg/hyphy/archive/refs/tags/${VERSION}.tar.gz && \
    mkdir -p /build/hyphy && \
    tar -xzf /tmp/hyphy-${VERSION}.tar.gz -C /build/hyphy --strip-components=1 && \
    rm -f /tmp/hyphy-${VERSION}.tar.gz && \
    cmake -S /build/hyphy -B /build/hyphy/build \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_INSTALL_PREFIX=/usr/local \
      -DBLA_VENDOR=OpenBLAS && \
    cmake --build /build/hyphy/build -j$(nproc) && \
    cmake --install /build/hyphy/build && \
    rm -rf /build/hyphy

FROM ${BASE}

RUN dnf install -y \
      libcurl zlib openblas libgomp && \
    dnf clean all && \
    rm -rf /var/cache/dnf

COPY --from=builder /usr/local/bin/hyphy /usr/local/bin/hyphy
COPY --from=builder /usr/local/share/hyphy /usr/local/share/hyphy

WORKDIR /workspace

USER root

CMD ["/bin/bash"]
