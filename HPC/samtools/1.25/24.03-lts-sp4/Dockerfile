ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=1.25

RUN dnf install -y \
        gcc make \
        zlib-devel bzip2-devel xz-devel \
        libcurl-devel openssl-devel \
        ncurses-devel && \
    dnf clean all

RUN curl -fSL --connect-timeout 60 --retry 3 --retry-delay 5 \
        -o /tmp/samtools-${VERSION}.tar.bz2 \
        https://github.com/samtools/samtools/releases/download/${VERSION}/samtools-${VERSION}.tar.bz2 && \
    tar -xjf /tmp/samtools-${VERSION}.tar.bz2 -C /tmp && \
    rm -f /tmp/samtools-${VERSION}.tar.bz2 && \
    cd /tmp/samtools-${VERSION} && \
    ./configure --prefix=/usr/local && \
    make -j"$(nproc)" && \
    make install && \
    rm -rf /tmp/samtools-${VERSION}

FROM ${BASE}

RUN dnf install -y \
        zlib bzip2 xz-libs \
        libcurl openssl-libs \
        ncurses-libs && \
    dnf clean all

COPY --from=builder /usr/local /usr/local

WORKDIR /data
USER root
CMD ["/bin/bash"]
