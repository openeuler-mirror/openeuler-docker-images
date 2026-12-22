ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=7.bba0d80
ARG COMMIT=bba0d801c0959d70de6735f0d6b8fff6dd4cab0a

RUN dnf install -y \
      gcc gcc-c++ make cmake \
      curl tar gzip \
      zlib-devel bzip2-devel \
      vim-common libatomic && \
    dnf clean all && rm -rf /var/cache/dnf

WORKDIR /opt/metaeuk

RUN curl -fSL --connect-timeout 30 --max-time 300 --retry 3 --retry-delay 5 \
      -o /tmp/metaeuk.tar.gz \
      https://github.com/soedinglab/metaeuk/archive/${COMMIT}.tar.gz && \
    echo "ff97c93e6024e37c1814718fc9e8e8044ece4737ec1a287dda149d9072b6defb  /tmp/metaeuk.tar.gz" | sha256sum -c - && \
    tar -xzf /tmp/metaeuk.tar.gz -C /opt/metaeuk --strip-components=1 && \
    rm -f /tmp/metaeuk.tar.gz

RUN mkdir -p /tmp/metaeuk-build && \
    if [ "$(uname -m)" = "aarch64" ]; then SIMD_FLAG="-DHAVE_ARM8=1"; else SIMD_FLAG="-DHAVE_SSE4_1=1"; fi && \
    cd /tmp/metaeuk-build && \
    cmake ${SIMD_FLAG} \
      -DCMAKE_BUILD_TYPE=Release \
      -DHAVE_MPI=0 \
      -DHAVE_TESTS=0 \
      -DVERSION_OVERRIDE=${VERSION} \
      /opt/metaeuk && \
    make -j$(nproc) && \
    install -D -m 0755 src/metaeuk /usr/local/bin/metaeuk && \
    install -D -m 0644 /opt/metaeuk/LICENCE.md /usr/local/share/licenses/metaeuk/LICENCE.md

FROM ${BASE}

ARG VERSION=7.bba0d80

RUN dnf install -y \
      gawk bash grep wget tar \
      libstdc++ libgomp libatomic \
      zlib bzip2 && \
    dnf clean all && rm -rf /var/cache/dnf

COPY --from=builder /usr/local/bin/metaeuk /usr/local/bin/metaeuk
COPY --from=builder /usr/local/share/licenses/metaeuk /usr/local/share/licenses/metaeuk

ENV VERSION=${VERSION}

WORKDIR /workspace
USER root

CMD ["metaeuk", "--help"]
