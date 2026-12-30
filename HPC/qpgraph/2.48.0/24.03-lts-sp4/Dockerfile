ARG BASE=openeuler/openeuler:24.03-lts-sp4
ARG VERSION=2.48.0

FROM ${BASE} AS builder
ARG VERSION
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
    /opt/conda/bin/conda create -y -n qpgraph -c conda-forge \
        r-base=4.6.2 \
        compilers \
        make \
        pkg-config \
        zlib \
        bzip2 \
        xz \
        libxml2-devel \
        libcurl \
        openssl \
        graphviz \
        file \
        binutils \
        findutils \
        diffutils && \
    /opt/conda/bin/conda clean -afy

ENV PATH=/opt/conda/envs/qpgraph/bin:$PATH
ENV VERSION=${VERSION}
ENV CFLAGS="-std=gnu17 -O2"
ENV CXXFLAGS="-std=gnu++17 -O2"

RUN Rscript -e 'options(timeout = 1200); \
    if (!requireNamespace("BiocManager", quietly = TRUE)) install.packages("BiocManager", repos = "https://cloud.r-project.org"); \
    BiocManager::install(version = "3.24", ask = FALSE, update = FALSE); \
    BiocManager::install("qpgraph", version = "3.24", ask = FALSE, update = FALSE, Ncpus = 4); \
    stopifnot(as.character(packageVersion("qpgraph")) == Sys.getenv("VERSION"))'

FROM ${BASE}
COPY --from=builder /opt/conda /opt/conda

ENV PATH=/opt/conda/envs/qpgraph/bin:$PATH

WORKDIR /workspace
USER root
CMD ["/bin/bash"]
