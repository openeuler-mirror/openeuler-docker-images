ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=2
ARG SAMTOOLS_VERSION=0.1.18

RUN dnf install -y \
      gcc gcc-c++ make \
      zlib-devel \
      curl tar gzip bzip2 ca-certificates && \
    dnf clean all && \
    rm -rf /var/cache/dnf

RUN mkdir -p /build/samtools /build/svseq2 && \
    curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o /tmp/samtools-${SAMTOOLS_VERSION}.tar.bz2 \
      https://sourceforge.net/projects/samtools/files/samtools/${SAMTOOLS_VERSION}/samtools-${SAMTOOLS_VERSION}.tar.bz2/download && \
    echo "71dab132e21c0766f0de84c2371a9157  /tmp/samtools-${SAMTOOLS_VERSION}.tar.bz2" | md5sum -c - && \
    tar -xjf /tmp/samtools-${SAMTOOLS_VERSION}.tar.bz2 -C /build/samtools --strip-components=1 && \
    rm -f /tmp/samtools-${SAMTOOLS_VERSION}.tar.bz2 && \
    make -C /build/samtools lib -j"$(nproc)"

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o /tmp/SVseq2_${VERSION}.tar.gz \
      https://sourceforge.net/projects/svseq2/files/SVseq2_${VERSION}/SVseq2_${VERSION}.tar.gz/download && \
    echo "7f7755480ef85e9c562d5df730efa676  /tmp/SVseq2_${VERSION}.tar.gz" | md5sum -c - && \
    tar -xzf /tmp/SVseq2_${VERSION}.tar.gz -C /build/svseq2 --strip-components=1 && \
    rm -f /tmp/SVseq2_${VERSION}.tar.gz && \
    if [ "$(uname -m)" = "aarch64" ]; then OPT_FLAGS="-O0"; else OPT_FLAGS="-O3"; fi && \
    make -C /build/svseq2 SAMTOOLS=/build/samtools/ \
      CFLAGS="-g -Wall ${OPT_FLAGS} -I/build/samtools/ -L/build/samtools/" \
      -j"$(nproc)" && \
    install -m 0755 /build/svseq2/SVseq2_${VERSION} /usr/local/bin/SVseq2_${VERSION} && \
    ln -s /usr/local/bin/SVseq2_${VERSION} /usr/local/bin/SVseq2 && \
    mkdir -p /usr/local/share/licenses/svseq2 && \
    cp /build/samtools/COPYING /usr/local/share/licenses/svseq2/samtools-COPYING

FROM ${BASE}

RUN dnf install -y \
      zlib \
      libstdc++ && \
    dnf clean all && \
    rm -rf /var/cache/dnf

COPY --from=builder /usr/local/ /usr/local/

ENV PATH=/usr/local/bin:$PATH

WORKDIR /workspace

USER root

CMD ["/bin/bash"]
