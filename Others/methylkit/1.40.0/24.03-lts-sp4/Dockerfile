ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=1.40.0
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
    /opt/conda/bin/mamba create -y -n methylkit -c conda-forge -c bioconda \
        r-base=4.5.3 \
        r-data.table=1.18.6.1 r-kernsmooth=2.23_27 r-emdbook=1.3.14 \
        r-gtools=3.9.5 r-mclust=6.1.4 r-mgcv=1.9_4 r-rcpp=1.1.2 r-r.utils=2.13.0 \
        bioconductor-biocgenerics=0.56.0 bioconductor-s4vectors=0.48.1 \
        bioconductor-iranges=2.44.0 bioconductor-seqinfo=1.0.0 \
        bioconductor-genomicranges=1.62.1 bioconductor-biostrings=2.78.0 \
        bioconductor-rsamtools=2.26.0 bioconductor-rtracklayer=1.70.1 \
        bioconductor-genomicalignments=1.46.0 bioconductor-limma=3.66.0 \
        bioconductor-rhtslib=3.6.0 bioconductor-qvalue=2.42.0 \
        bioconductor-fastseg=1.56.0 \
        compilers make pkg-config zlib bzip2 xz libcurl openssl libxml2-devel && \
    /opt/conda/bin/conda clean -afy

RUN cd /tmp && \
    curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
        -o methylKit.tar.gz \
        https://bioconductor.org/packages/3.24/bioc/src/contrib/methylKit_${VERSION}.tar.gz && \
    echo "917d80ea6771e5f7380fb3fd39aa77f62f4f9c3079a55941a1643d62923a2b02  methylKit.tar.gz" | sha256sum -c - && \
    /opt/conda/bin/conda run --no-capture-output -n methylkit R CMD INSTALL methylKit.tar.gz && \
    /opt/conda/bin/conda run --no-capture-output -n methylkit Rscript -e 'suppressPackageStartupMessages(library(methylKit))' && \
    rm -f methylKit.tar.gz

FROM ${BASE}

ARG VERSION=1.40.0

COPY --from=builder /opt/conda /opt/conda

ENV PATH=/opt/conda/envs/methylkit/bin:$PATH
ENV VERSION=${VERSION}

WORKDIR /workspace
USER root
CMD ["R"]
