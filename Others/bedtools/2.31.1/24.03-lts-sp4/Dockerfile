ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=2.31.1

RUN dnf install -y \
      gcc gcc-c++ make \
      zlib-devel bzip2-devel xz-devel \
      curl ca-certificates tar gzip && \
    dnf clean all

WORKDIR /opt/bedtools

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o bedtools-${VERSION}.tar.gz \
      "https://github.com/arq5x/bedtools2/releases/download/v${VERSION}/bedtools-${VERSION}.tar.gz" && \
    echo "fc7e660c2279b1e008b80aca0165a4a157daf4994d08a533ee925d73ce732b97  bedtools-${VERSION}.tar.gz" | sha256sum -c - && \
    tar -xzf bedtools-${VERSION}.tar.gz --strip-components=1 && \
    rm -f bedtools-${VERSION}.tar.gz && \
    make -j"$(nproc)" && \
    make install prefix=/usr/local

FROM ${BASE}

ARG VERSION=2.31.1

RUN dnf install -y \
      zlib bzip2-libs xz-libs \
      libstdc++ libgcc && \
    dnf clean all

COPY --from=builder /usr/local/bin /usr/local/bin
COPY --from=builder /opt/bedtools/LICENSE /usr/local/share/licenses/bedtools/LICENSE

ENV VERSION=${VERSION}

WORKDIR /workspace
USER root

CMD ["bedtools", "--help"]
