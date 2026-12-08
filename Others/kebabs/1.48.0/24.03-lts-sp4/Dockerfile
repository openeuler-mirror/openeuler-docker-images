ARG BASE=openeuler/openeuler:24.03-lts-sp4
ARG VERSION=1.48.0

FROM ${BASE} AS builder

ARG VERSION

RUN dnf install -y \
      gcc gcc-c++ gcc-gfortran make \
      diffutils findutils file perl \
      R R-devel \
      readline-devel pcre2-devel libcurl-devel \
      xz-devel bzip2-devel zlib-devel && \
    dnf clean all

RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o /tmp/kebabs-${VERSION}.tar.gz \
      https://bioconductor.org/packages/3.24/bioc/src/contrib/kebabs_${VERSION}.tar.gz && \
    curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o /tmp/Matrix-1.6-5.tar.gz \
      https://cran.r-project.org/src/contrib/Archive/Matrix/Matrix_1.6-5.tar.gz

ENV VERSION=${VERSION}

RUN Rscript -e 'options(repos = c(CRAN = "https://cloud.r-project.org", BioCsoft = "https://bioconductor.org/packages/3.12/bioc", BioCann = "https://bioconductor.org/packages/3.12/data/annotation", BioCexp = "https://bioconductor.org/packages/3.12/data/experiment"), timeout = 1800); install.packages(c("Rcpp", "kernlab", "e1071", "LiblineaR", "apcluster")); install.packages("Biostrings")'

RUN R CMD INSTALL /tmp/Matrix-1.6-5.tar.gz && \
    R CMD INSTALL /tmp/kebabs-${VERSION}.tar.gz && \
    Rscript -e 'stopifnot(as.character(packageVersion("kebabs")) == Sys.getenv("VERSION"))' && \
    rm -f /tmp/Matrix-1.6-5.tar.gz /tmp/kebabs-${VERSION}.tar.gz

FROM ${BASE}

RUN dnf install -y \
      R \
      readline libcurl pcre2 xz-libs bzip2-libs zlib \
      libgfortran libquadmath libgomp libstdc++ libgcc && \
    dnf clean all

COPY --from=builder /usr/lib64/R/library /usr/lib64/R/library

WORKDIR /workspace
USER root
CMD ["R"]
