ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=2.5.3

RUN dnf install -y \
      gcc gcc-c++ cmake make \
      zlib-devel \
      curl ca-certificates tar gzip && \
    dnf clean all && \
    rm -rf /var/cache/dnf

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o /tmp/bamtools-${VERSION}.tar.gz \
      https://github.com/pezmaster31/bamtools/archive/refs/tags/v${VERSION}.tar.gz && \
    mkdir -p /build/bamtools && \
    tar -xzf /tmp/bamtools-${VERSION}.tar.gz --strip-components=1 -C /build/bamtools && \
    rm -f /tmp/bamtools-${VERSION}.tar.gz && \
    cmake -S /build/bamtools -B /build/bamtools/build \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_INSTALL_PREFIX=/usr/local \
      -DCMAKE_INSTALL_LIBDIR=lib && \
    cmake --build /build/bamtools/build -j"$(nproc)" && \
    cmake --install /build/bamtools/build && \
    mkdir -p /usr/local/share/licenses/bamtools && \
    cp /build/bamtools/LICENSE /usr/local/share/licenses/bamtools/LICENSE && \
    rm -rf /build/bamtools

FROM ${BASE}

RUN dnf install -y zlib && \
    dnf clean all && \
    rm -rf /var/cache/dnf

COPY --from=builder /usr/local/ /usr/local/

ENV PATH=/usr/local/bin:$PATH

WORKDIR /workspace

USER root

CMD ["/bin/bash"]
