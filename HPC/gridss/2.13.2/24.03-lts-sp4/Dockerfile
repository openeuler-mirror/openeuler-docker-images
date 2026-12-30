ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=2.13.2

RUN dnf install -y \
      gcc make \
      zlib-devel bzip2-devel xz-devel \
      libcurl-devel openssl-devel && \
    dnf clean all

RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 --max-time 360 \
      -o /tmp/gridss-${VERSION}.tar.gz \
      https://github.com/PapenfussLab/gridss/releases/download/v${VERSION}/gridss-${VERSION}.tar.gz && \
    echo "4d5651b1fc27928c0f76f1e8e7b90a74e6feae0c1cb9abea17fa2bd359f1d704  /tmp/gridss-${VERSION}.tar.gz" | sha256sum -c - && \
    mkdir -p /tmp/gridss /tmp/gridsstools && \
    tar -xzf /tmp/gridss-${VERSION}.tar.gz -C /tmp/gridss && \
    tar -xzf /tmp/gridss/gridsstools-src-${VERSION}.tar.gz -C /tmp/gridsstools && \
    cd /tmp/gridsstools/gridsstools/htslib && \
    rm -f .git config.mk config.h config.log config.status htslib.pc.tmp htslib_static.mk && \
    ./configure && \
    make -j$(nproc) libhts.a htslib_static.mk && \
    cd .. && \
    rm -f config.status && \
    ./configure && \
    make -j$(nproc) gridsstools && \
    install -m 0755 gridsstools /tmp/gridss/gridsstools && \
    chmod 0755 /tmp/gridss/gridss \
      /tmp/gridss/gridss_annotate_vcf_kraken2 \
      /tmp/gridss/gridss_annotate_vcf_repeatmasker \
      /tmp/gridss/gridss_extract_overlapping_fragments \
      /tmp/gridss/gridss_somatic_filter \
      /tmp/gridss/virusbreakend \
      /tmp/gridss/virusbreakend-build && \
    chmod 0644 /tmp/gridss/gridss.config.R \
      /tmp/gridss/libgridss.R \
      /tmp/gridss/LICENSE \
      /tmp/gridss/gridss-${VERSION}-gridss-jar-with-dependencies.jar && \
    rm -rf /tmp/gridsstools /tmp/gridss-${VERSION}.tar.gz /tmp/gridss/gridsstools-src-${VERSION}.tar.gz

FROM ${BASE}

ARG VERSION=2.13.2

RUN dnf install -y \
      java-11-openjdk-headless \
      R \
      samtools bwa \
      util-linux time \
      bzip2-libs xz-libs libcurl openssl-libs zlib && \
    dnf clean all

COPY --from=builder /tmp/gridss /opt/gridss

ENV PATH=/opt/gridss:$PATH \
    GRIDSS_JAR=/opt/gridss/gridss-${VERSION}-gridss-jar-with-dependencies.jar

WORKDIR /data

USER root
CMD ["/bin/bash"]
