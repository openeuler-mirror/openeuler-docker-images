ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=1.30.0
ARG TARGETARCH
ARG MINIFORGE_VERSION=26.3.2-3

RUN dnf install -y \
        curl git which bzip2 \
        gcc gcc-c++ make \
        zlib-devel openssl-devel libcurl-devel && \
    dnf clean all && rm -rf /var/cache/dnf

RUN CONDA_ARCH=x86_64; \
    if [ "$TARGETARCH" = "arm64" ]; then CONDA_ARCH=aarch64; fi && \
    cd /tmp && \
    curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 -O \
        https://github.com/conda-forge/miniforge/releases/download/${MINIFORGE_VERSION}/Miniforge3-${MINIFORGE_VERSION}-Linux-${CONDA_ARCH}.sh && \
    curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 -O \
        https://github.com/conda-forge/miniforge/releases/download/${MINIFORGE_VERSION}/Miniforge3-${MINIFORGE_VERSION}-Linux-${CONDA_ARCH}.sh.sha256 && \
    sha256sum -c Miniforge3-${MINIFORGE_VERSION}-Linux-${CONDA_ARCH}.sh.sha256 && \
    bash Miniforge3-${MINIFORGE_VERSION}-Linux-${CONDA_ARCH}.sh -b -p /opt/conda && \
    rm -f Miniforge3-${MINIFORGE_VERSION}-Linux-${CONDA_ARCH}.sh*

RUN /opt/conda/bin/conda create -y -n batchelor --override-channels -c conda-forge -c bioconda \
        r-base=4.5.3 \
        compilers \
        r-rcpp=1.1.2 \
        r-igraph=2.3.4 \
        bioconductor-biocgenerics=0.58.1 \
        bioconductor-s4vectors=0.50.3 \
        bioconductor-summarizedexperiment=1.42.0 \
        bioconductor-singlecellexperiment=1.34.0 \
        bioconductor-sparsearray=1.12.3 \
        bioconductor-delayedarray=0.38.2 \
        bioconductor-biocparallel=1.46.0 \
        bioconductor-biocneighbors=2.6.0 \
        bioconductor-biocsingular=1.28.1 \
        bioconductor-scuttle=1.22.0 \
        bioconductor-scaledmatrix=1.20.0 \
        bioconductor-beachmat=2.28.0 && \
    /opt/conda/bin/conda clean -afy

ENV PATH=/opt/conda/envs/batchelor/bin:$PATH

RUN cd /tmp && \
    curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 -O \
        https://bioconductor.org/packages/3.24/bioc/src/contrib/sparseMatrixStats_1.26.0.tar.gz && \
    echo "679a99778c8f19caef04087a027e82a0  sparseMatrixStats_1.26.0.tar.gz" | md5sum -c - && \
    curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 -O \
        https://bioconductor.org/packages/3.24/bioc/src/contrib/ResidualMatrix_1.24.0.tar.gz && \
    echo "195d418937ec9056909d7ae88c67fc9b  ResidualMatrix_1.24.0.tar.gz" | md5sum -c - && \
    curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 -O \
        https://bioconductor.org/packages/3.24/bioc/src/contrib/DelayedMatrixStats_1.36.0.tar.gz && \
    echo "86ef5819bbebe6b243c9f0197af1b26b  DelayedMatrixStats_1.36.0.tar.gz" | md5sum -c - && \
    curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 -O \
        https://bioconductor.org/packages/3.24/bioc/src/contrib/batchelor_${VERSION}.tar.gz && \
    echo "e3398bd648324404edf2c28d2567614c  batchelor_${VERSION}.tar.gz" | md5sum -c - && \
    R CMD INSTALL sparseMatrixStats_1.26.0.tar.gz && \
    R CMD INSTALL ResidualMatrix_1.24.0.tar.gz && \
    R CMD INSTALL DelayedMatrixStats_1.36.0.tar.gz && \
    R CMD INSTALL batchelor_${VERSION}.tar.gz && \
    rm -f /tmp/*.tar.gz

FROM ${BASE}

COPY --from=builder /opt/conda /opt/conda

ENV PATH=/opt/conda/envs/batchelor/bin:$PATH

WORKDIR /workspace
USER root

CMD ["R"]
