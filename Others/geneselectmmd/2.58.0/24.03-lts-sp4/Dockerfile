ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=2.58.0

RUN dnf install -y \
      gcc gcc-c++ gcc-gfortran make \
      diffutils findutils file perl \
      R R-devel \
      readline-devel pcre2-devel libcurl-devel \
      xz-devel bzip2-devel zlib-devel && \
    dnf clean all

RUN cd /tmp && \
    curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 -o BiocGenerics_0.36.1.tar.gz \
        https://bioconductor.org/packages/3.12/bioc/src/contrib/BiocGenerics_0.36.1.tar.gz && \
    echo "8d9c499f9137c64259f2277f41005e1c  BiocGenerics_0.36.1.tar.gz" | md5sum -c - && \
    curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 -o Biobase_2.50.0.tar.gz \
        https://bioconductor.org/packages/3.12/bioc/src/contrib/Biobase_2.50.0.tar.gz && \
    echo "fc0fb1f68f2aed8b314c8347afb2257c  Biobase_2.50.0.tar.gz" | md5sum -c - && \
    curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 -o limma_3.46.0.tar.gz \
        https://bioconductor.org/packages/3.12/bioc/src/contrib/limma_3.46.0.tar.gz && \
    echo "9cea3df170cedf139a4e158f9f7cd8e5  limma_3.46.0.tar.gz" | md5sum -c - && \
    curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 -o GeneSelectMMD_${VERSION}.tar.gz \
        https://bioconductor.org/packages/3.24/bioc/src/contrib/GeneSelectMMD_${VERSION}.tar.gz && \
    echo "9317e1360c805b6054a47385285c0791235649935dc51d3f0179c62c1330231f  GeneSelectMMD_${VERSION}.tar.gz" | sha256sum -c - && \
    R CMD INSTALL BiocGenerics_0.36.1.tar.gz && \
    R CMD INSTALL Biobase_2.50.0.tar.gz && \
    R CMD INSTALL limma_3.46.0.tar.gz && \
    R CMD INSTALL GeneSelectMMD_${VERSION}.tar.gz && \
    Rscript -e "stopifnot(as.character(packageVersion('GeneSelectMMD')) == '${VERSION}')" && \
    rm -f /tmp/*.tar.gz

FROM ${BASE}

ARG VERSION=2.58.0

RUN dnf install -y --setopt=install_weak_deps=False \
      R-core \
      readline libcurl pcre2 xz-libs bzip2-libs zlib \
      libgfortran libquadmath libgomp libstdc++ libgcc && \
    dnf clean all

COPY --from=builder /usr/lib64/R/library /usr/lib64/R/library

ENV VERSION=${VERSION}

WORKDIR /workspace
USER root

CMD ["R"]
