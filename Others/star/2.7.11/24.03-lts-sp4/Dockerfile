ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=2.7.11
ARG STAR_TAG=2.7.11b

RUN dnf install -y \
      gcc gcc-c++ make \
      zlib-devel vim-common && \
    dnf clean all

WORKDIR /opt/star

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o star.tar.gz \
      https://github.com/alexdobin/STAR/archive/refs/tags/${STAR_TAG}.tar.gz && \
    echo "3f65305e4112bd154c7e22b333dcdaafc681f4a895048fa30fa7ae56cac408e7  star.tar.gz" | sha256sum -c - && \
    tar -xzf star.tar.gz --strip-components=1 && \
    rm -f star.tar.gz

RUN if [ "$(uname -m)" = "aarch64" ]; then SIMD_FLAGS=""; else SIMD_FLAGS="-mavx2"; fi && \
    make -C source STAR -j"$(nproc)" CXXFLAGS_SIMD="${SIMD_FLAGS}"

FROM ${BASE}

ARG VERSION=2.7.11

COPY --from=builder /opt/star/source/STAR /usr/local/bin/STAR

WORKDIR /data
USER root

CMD ["STAR", "--help"]
