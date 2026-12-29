ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=2.5.5

RUN dnf install -y \
      gcc gcc-c++ make \
      zlib-devel \
      curl tar gzip && \
    dnf clean all && \
    curl -fSL --connect-timeout 30 --retry 3 \
      -o /tmp/bowtie2.tar.gz \
      https://github.com/BenLangmead/bowtie2/archive/refs/tags/v${VERSION}.tar.gz && \
    mkdir -p /tmp/bowtie2 && \
    tar -xzf /tmp/bowtie2.tar.gz -C /tmp/bowtie2 --strip-components=1 && \
    if [ "$(uname -m)" = "aarch64" ]; then \
      curl -fSL --connect-timeout 30 --retry 3 \
        -o /tmp/simde.tar.gz \
        https://github.com/simd-everywhere/simde-no-tests/archive/f6a0b3b2882226e98496be9147265e05c7127c1f.tar.gz && \
      tar -xzf /tmp/simde.tar.gz -C /tmp/bowtie2/third_party/simde --strip-components=1 && \
      rm -f /tmp/simde.tar.gz; \
    fi && \
    cd /tmp/bowtie2 && \
    make -j"$(nproc)" all && \
    make install DESTDIR=/opt/bowtie2 PREFIX=/usr/local && \
    rm -rf /tmp/bowtie2 /tmp/bowtie2.tar.gz

FROM ${BASE}

RUN dnf install -y \
      perl \
      zlib && \
    dnf clean all

COPY --from=builder /opt/bowtie2/usr/local/bin/ /usr/local/bin/

WORKDIR /workspace

CMD ["/bin/bash"]
