ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=1.4.0
ARG LIBDEFLATE_VERSION=1.24

RUN dnf install -y \
      gcc gcc-c++ make cmake pkgconf-pkg-config \
      libisal-devel highway-devel \
      curl ca-certificates tar gzip && \
    dnf clean all && \
    rm -rf /var/cache/dnf

WORKDIR /opt/build

RUN curl -fSL --connect-timeout 30 --max-time 300 --retry 3 --retry-delay 5 \
      -o libdeflate-${LIBDEFLATE_VERSION}.tar.gz \
      https://github.com/ebiggers/libdeflate/archive/refs/tags/v${LIBDEFLATE_VERSION}.tar.gz && \
    tar -xzf libdeflate-${LIBDEFLATE_VERSION}.tar.gz && \
    cmake -S libdeflate-${LIBDEFLATE_VERSION} -B libdeflate-build \
      -DCMAKE_INSTALL_PREFIX=/usr/local \
      -DCMAKE_BUILD_TYPE=Release \
      -DBUILD_SHARED_LIBS=OFF && \
    cmake --build libdeflate-build -j"$(nproc)" && \
    cmake --install libdeflate-build && \
    rm -rf libdeflate-${LIBDEFLATE_VERSION} libdeflate-build libdeflate-${LIBDEFLATE_VERSION}.tar.gz

RUN curl -fSL --connect-timeout 30 --max-time 300 --retry 3 --retry-delay 5 \
      -o fastp-${VERSION}.tar.gz \
      https://github.com/OpenGene/fastp/archive/refs/tags/v${VERSION}.tar.gz && \
    tar -xzf fastp-${VERSION}.tar.gz && \
    cd fastp-${VERSION} && \
    make -j"$(nproc)" LIBRARY_DIRS="/usr/local/lib64 /usr/local/lib /usr/lib64 /usr/lib" && \
    make install PREFIX=/usr/local && \
    rm -f /opt/build/fastp-${VERSION}.tar.gz

FROM ${BASE}

ARG VERSION=1.4.0

RUN dnf install -y \
      libisal highway && \
    dnf clean all && \
    rm -rf /var/cache/dnf

COPY --from=builder /usr/local/bin/fastp /usr/local/bin/fastp
COPY --from=builder /opt/build/fastp-${VERSION}/LICENSE /usr/local/share/licenses/fastp/LICENSE

ENV VERSION=${VERSION}

WORKDIR /workspace

USER root

CMD ["fastp", "--help"]
