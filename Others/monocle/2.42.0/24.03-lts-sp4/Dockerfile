ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=2.42.0
ARG MINIFORGE_VERSION=26.3.2-3

RUN dnf install -y \
        curl git which bzip2 \
        gcc gcc-c++ make \
        zlib-devel openssl-devel libcurl-devel && \
    dnf clean all && rm -rf /var/cache/dnf

RUN CONDA_ARCH=x86_64; \
    if [ "$(uname -m)" = "aarch64" ]; then CONDA_ARCH=aarch64; fi && \
    cd /tmp && \
    curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 -O \
        https://github.com/conda-forge/miniforge/releases/download/${MINIFORGE_VERSION}/Miniforge3-${MINIFORGE_VERSION}-Linux-${CONDA_ARCH}.sh && \
    curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 -O \
        https://github.com/conda-forge/miniforge/releases/download/${MINIFORGE_VERSION}/Miniforge3-${MINIFORGE_VERSION}-Linux-${CONDA_ARCH}.sh.sha256 && \
    sha256sum -c Miniforge3-${MINIFORGE_VERSION}-Linux-${CONDA_ARCH}.sh.sha256 && \
    bash Miniforge3-${MINIFORGE_VERSION}-Linux-${CONDA_ARCH}.sh -b -p /opt/conda && \
    rm -f Miniforge3-${MINIFORGE_VERSION}-Linux-${CONDA_ARCH}.sh*

RUN /opt/conda/bin/conda create -y -n monocle --override-channels -c conda-forge -c bioconda \
        python=3.13 \
        r-base=4.5.3 \
        compilers \
        bioconductor-biobase=2.70.0 \
        bioconductor-biocgenerics=0.56.0 \
        bioconductor-biocviews=1.78.2 \
        bioconductor-hsmmsinglecell=1.30.0 \
        bioconductor-limma=3.68.5 \
        r-cluster r-combinat r-ddrtree r-dplyr r-fastica r-ggplot2 \
        r-igraph r-irlba r-leidenbase r-mass r-matrix r-matrixstats \
        r-pheatmap r-plyr r-proxy r-rann r-rcpp r-reshape2 r-rtsne \
        r-slam r-stringr r-tibble r-vgam r-viridis \
        libblas liblapack zlib liblzma-devel && \
    /opt/conda/bin/conda clean -afy

ENV PATH=/opt/conda/envs/monocle/bin:$PATH

RUN cd /tmp && \
    curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 -o monocle_${VERSION}.tar.gz \
        https://bioconductor.org/packages/3.24/bioc/src/contrib/monocle_${VERSION}.tar.gz && \
    echo "08082184fbeb37528464796d8b848f097764bd2cf6d009e018c92b80c812cc89  monocle_${VERSION}.tar.gz" | sha256sum -c - && \
    R CMD INSTALL monocle_${VERSION}.tar.gz && \
    rm -f monocle_${VERSION}.tar.gz

FROM ${BASE}

ARG VERSION=2.42.0

COPY --from=builder /opt/conda /opt/conda

ENV PATH=/opt/conda/envs/monocle/bin:$PATH
ENV VERSION=${VERSION}

WORKDIR /workspace
USER root

CMD ["R"]
