ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=1.62.0
ARG TARGETARCH

RUN CONDA_ARCH=x86_64; \
    if [ "$TARGETARCH" = "arm64" ]; then CONDA_ARCH=aarch64; fi && \
    cd /tmp && \
    curl -fSL --connect-timeout 30 --retry 3 -O \
        https://github.com/conda-forge/miniforge/releases/download/26.3.2-3/Miniforge3-26.3.2-3-Linux-${CONDA_ARCH}.sh && \
    curl -fSL --connect-timeout 30 --retry 3 -O \
        https://github.com/conda-forge/miniforge/releases/download/26.3.2-3/Miniforge3-26.3.2-3-Linux-${CONDA_ARCH}.sh.sha256 && \
    sha256sum -c Miniforge3-26.3.2-3-Linux-${CONDA_ARCH}.sh.sha256 && \
    bash Miniforge3-26.3.2-3-Linux-${CONDA_ARCH}.sh -b -p /opt/conda && \
    rm -f Miniforge3-26.3.2-3-Linux-${CONDA_ARCH}.sh* && \
    /opt/conda/bin/mamba create -y -n biovizbase -c conda-forge -c bioconda \
        r-base=4.5.3 \
        r-scales r-hmisc r-rcolorbrewer r-dichromat r-rlang \
        bioconductor-biocgenerics=0.56.0 bioconductor-s4vectors=0.48.1 \
        bioconductor-iranges=2.44.0 bioconductor-seqinfo=1.0.0 \
        bioconductor-genomeinfodb=1.46.2 bioconductor-genomicranges=1.62.1 \
        bioconductor-biostrings=2.78.0 bioconductor-rsamtools=2.26.0 \
        bioconductor-genomicalignments=1.46.0 bioconductor-genomicfeatures=1.62.0 \
        bioconductor-annotationdbi=1.72.0 bioconductor-variantannotation=1.56.0 \
        bioconductor-ensembldb=2.34.0 bioconductor-annotationfilter=1.34.0 \
        bioconductor-summarizedexperiment=1.40.0 \
        compilers make pkg-config zlib bzip2 xz libcurl openssl libxml2-devel && \
    /opt/conda/bin/conda clean -afy

RUN cd /tmp && \
    curl -fSL --connect-timeout 30 --retry 3 -o biovizBase.tar.gz \
        https://bioconductor.org/packages/3.24/bioc/src/contrib/biovizBase_${VERSION}.tar.gz && \
    echo "6be74872009e358475bf7e2cdc688b7bd5e34215e62ac06e6119cd7b19c624d4  biovizBase.tar.gz" | sha256sum -c - && \
    /opt/conda/bin/conda run --no-capture-output -n biovizbase R CMD INSTALL biovizBase.tar.gz && \
    rm -f biovizBase.tar.gz

FROM ${BASE}

ARG VERSION=1.62.0

COPY --from=builder /opt/conda /opt/conda

ENV PATH=/opt/conda/envs/biovizbase/bin:$PATH
ENV VERSION=${VERSION}

WORKDIR /workspace
USER root
CMD ["/bin/bash"]
