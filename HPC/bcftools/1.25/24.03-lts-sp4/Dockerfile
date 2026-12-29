ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=1.25

RUN dnf install -y \
        gcc make \
        zlib-devel bzip2-devel xz-devel \
        libcurl-devel openssl-devel && \
    dnf clean all

RUN curl -fSL --connect-timeout 60 --retry 3 --retry-delay 5 \
        -o /tmp/bcftools-${VERSION}.tar.bz2 \
        https://github.com/samtools/bcftools/releases/download/${VERSION}/bcftools-${VERSION}.tar.bz2 && \
    tar -xjf /tmp/bcftools-${VERSION}.tar.bz2 -C /tmp && \
    rm -f /tmp/bcftools-${VERSION}.tar.bz2 && \
    cd /tmp/bcftools-${VERSION} && \
    ./configure --prefix=/usr/local && \
    make -j"$(nproc)" && \
    make install && \
    rm -rf /tmp/bcftools-${VERSION}

FROM ${BASE}

RUN dnf install -y \
        zlib bzip2 xz-libs \
        libcurl openssl-libs && \
    dnf clean all

COPY --from=builder /usr/local /usr/local

ENV BCFTOOLS_PLUGINS=/usr/local/libexec/bcftools

WORKDIR /data
USER root
CMD ["/bin/bash"]
