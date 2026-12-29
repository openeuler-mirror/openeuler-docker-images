ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=1.96.0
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
    /opt/conda/bin/conda create -y -n genefilter -c conda-forge \
        r-base=4.6.2 \
        compilers \
        zlib \
        bzip2 \
        xz \
        libxml2-devel && \
    /opt/conda/bin/conda clean -afy

ENV PATH=/opt/conda/envs/genefilter/bin:$PATH

RUN R -e "options(timeout=1200); install.packages('BiocManager', repos='https://cloud.r-project.org/')" && \
    R -e "options(timeout=1200, repos=c(CRAN='https://cloud.r-project.org/')); BiocManager::install(version='3.24', update=TRUE, ask=FALSE)" && \
    R -e "options(timeout=1200, repos=c(CRAN='https://cloud.r-project.org/')); BiocManager::install(c('MatrixGenerics', 'AnnotationDbi', 'annotate', 'Biobase', 'survival'), version='3.24', update=FALSE, ask=FALSE)" && \
    curl -fSL --connect-timeout 30 --retry 3 -o /tmp/genefilter_${VERSION}.tar.gz \
        https://bioconductor.org/packages/3.24/bioc/src/contrib/genefilter_${VERSION}.tar.gz && \
    R CMD INSTALL /tmp/genefilter_${VERSION}.tar.gz && \
    rm -f /tmp/genefilter_${VERSION}.tar.gz && \
    R -e "stopifnot(as.character(packageVersion('genefilter')) == '${VERSION}')"

FROM ${BASE}

COPY --from=builder /opt/conda /opt/conda

ENV PATH=/opt/conda/envs/genefilter/bin:$PATH

WORKDIR /workspace
USER root
CMD ["/bin/bash"]
