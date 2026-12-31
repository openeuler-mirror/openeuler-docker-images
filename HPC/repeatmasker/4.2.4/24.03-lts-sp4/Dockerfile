ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=4.2.4
ARG TRF_VERSION=4.09.1
ARG RMBLAST_VERSION=2.17.1
ARG BLAST_VERSION=2.17.0

RUN dnf install -y \
      gcc gcc-c++ make patch diffutils cpio perl \
      zlib-devel bzip2-devel zstd-devel sqlite-devel \
      curl tar gzip ca-certificates && \
    dnf clean all && \
    rm -rf /var/cache/dnf

RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o /tmp/trf-${TRF_VERSION}.tar.gz \
      https://github.com/Benson-Genomics-Lab/TRF/archive/refs/tags/v${TRF_VERSION}.tar.gz && \
    mkdir -p /build/trf && \
    tar -xzf /tmp/trf-${TRF_VERSION}.tar.gz -C /build/trf --strip-components=1 && \
    rm -f /tmp/trf-${TRF_VERSION}.tar.gz && \
    cd /build/trf && \
    ./configure --prefix=/usr/local/trf && \
    make -j$(nproc) && \
    make install && \
    rm -rf /build/trf

RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o /tmp/ncbi-blast-${BLAST_VERSION}-src.tar.gz \
      https://ftp.ncbi.nlm.nih.gov/blast/executables/blast+/${BLAST_VERSION}/ncbi-blast-${BLAST_VERSION}+-src.tar.gz && \
    curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o /tmp/isb-${RMBLAST_VERSION}-rmblast.patch.gz \
      https://www.repeatmasker.org/rmblast/isb-${RMBLAST_VERSION}+-rmblast.patch.gz && \
    mkdir -p /build/rmblast && \
    tar -xzf /tmp/ncbi-blast-${BLAST_VERSION}-src.tar.gz -C /build/rmblast --strip-components=1 && \
    gunzip -c /tmp/isb-${RMBLAST_VERSION}-rmblast.patch.gz > /build/rmblast.patch && \
    cd /build/rmblast && \
    patch -p1 < /build/rmblast.patch && \
    cd c++ && \
    ./configure \
      --with-mt \
      --without-debug \
      --without-krb5 \
      --without-openssl \
      --with-projects=scripts/projects/rmblastn/project.lst \
      --prefix=/usr/local/rmblast && \
    make -j$(nproc) && \
    make install && \
    rm -rf /build/rmblast /build/rmblast.patch /tmp/ncbi-blast-${BLAST_VERSION}-src.tar.gz /tmp/isb-${RMBLAST_VERSION}-rmblast.patch.gz

RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o /tmp/RepeatMasker-${VERSION}.tar.gz \
      https://www.repeatmasker.org/RepeatMasker/RepeatMasker-${VERSION}.tar.gz && \
    mkdir -p /usr/local/RepeatMasker && \
    tar -xzf /tmp/RepeatMasker-${VERSION}.tar.gz -C /usr/local/RepeatMasker --strip-components=1 && \
    rm -f /tmp/RepeatMasker-${VERSION}.tar.gz && \
    cd /usr/local/RepeatMasker && \
    perl ./configure \
      -perlbin /usr/bin/perl \
      -trf_prgm /usr/local/trf/bin/trf \
      -rmblast_dir /usr/local/rmblast/bin \
      -default_search_engine rmblast < /dev/null

FROM ${BASE}

RUN dnf install -y \
      perl \
      python3-h5py && \
    dnf clean all && \
    rm -rf /var/cache/dnf

COPY --from=builder /usr/local/RepeatMasker /usr/local/RepeatMasker
COPY --from=builder /usr/local/trf /usr/local/trf
COPY --from=builder /usr/local/rmblast /usr/local/rmblast

ENV PATH=/usr/local/RepeatMasker:/usr/local/trf/bin:/usr/local/rmblast/bin:${PATH}

WORKDIR /workspace
USER root
CMD ["/bin/bash"]
