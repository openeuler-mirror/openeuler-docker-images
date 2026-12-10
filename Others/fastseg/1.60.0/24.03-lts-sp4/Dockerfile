ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=1.60.0

RUN dnf install -y \
      R R-devel \
      gcc gcc-c++ gcc-gfortran make \
      perl diffutils findutils file \
      libcurl-devel zlib-devel bzip2-devel xz-devel pcre2-devel openssl-devel && \
    dnf clean all && rm -rf /var/cache/dnf

RUN set -e; \
    cd /tmp; \
    B=https://bioconductor.org/packages/3.12/bioc/src/contrib; \
    A=https://bioconductor.org/packages/3.12/data/annotation/src/contrib; \
    F=https://bioconductor.org/packages/3.24/bioc/src/contrib; \
    curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 -o bitops_1.0-7.tar.gz \
        https://cran.r-project.org/src/contrib/Archive/bitops/bitops_1.0-7.tar.gz; \
    echo "e9b5fc92c39f94a10cd0e13f3d6e2a9c17b75ea01467077a51d47a5f708517c4  bitops_1.0-7.tar.gz" | sha256sum -c -; \
    curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 -o RCurl_1.98-1.14.tar.gz \
        https://cran.r-project.org/src/contrib/Archive/RCurl/RCurl_1.98-1.14.tar.gz; \
    echo "eead278694471dfa9bd2f256d229eebed782e71dc1c734fb457ec35377f303cf  RCurl_1.98-1.14.tar.gz" | sha256sum -c -; \
    curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 -o BiocGenerics_0.36.1.tar.gz \
        ${B}/BiocGenerics_0.36.1.tar.gz; \
    echo "8d9c499f9137c64259f2277f41005e1c  BiocGenerics_0.36.1.tar.gz" | md5sum -c -; \
    curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 -o zlibbioc_1.36.0.tar.gz \
        ${B}/zlibbioc_1.36.0.tar.gz; \
    echo "adba470555858709370db859d7ce5382  zlibbioc_1.36.0.tar.gz" | md5sum -c -; \
    curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 -o S4Vectors_0.28.1.tar.gz \
        ${B}/S4Vectors_0.28.1.tar.gz; \
    echo "c90b69bd53cac8c07a3cf3bc474cd30a  S4Vectors_0.28.1.tar.gz" | md5sum -c -; \
    curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 -o IRanges_2.24.1.tar.gz \
        ${B}/IRanges_2.24.1.tar.gz; \
    echo "d80e152955f2984fea28f4c7eb704508  IRanges_2.24.1.tar.gz" | md5sum -c -; \
    curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 -o XVector_0.30.0.tar.gz \
        ${B}/XVector_0.30.0.tar.gz; \
    echo "cd3d6f5db37376aa19cfcea51fb076fa  XVector_0.30.0.tar.gz" | md5sum -c -; \
    curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 -o GenomeInfoDbData_1.2.4.tar.gz \
        ${A}/GenomeInfoDbData_1.2.4.tar.gz; \
    echo "b5374ca4c7ab353baea9dc2f39a96ebf  GenomeInfoDbData_1.2.4.tar.gz" | md5sum -c -; \
    curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 -o GenomeInfoDb_1.26.7.tar.gz \
        ${B}/GenomeInfoDb_1.26.7.tar.gz; \
    echo "17bb177838890de8702414f7c6f69c85  GenomeInfoDb_1.26.7.tar.gz" | md5sum -c -; \
    curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 -o GenomicRanges_1.42.0.tar.gz \
        ${B}/GenomicRanges_1.42.0.tar.gz; \
    echo "03bc0867ceaa7a1b2dbee00f9723f230  GenomicRanges_1.42.0.tar.gz" | md5sum -c -; \
    curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 -o Biobase_2.50.0.tar.gz \
        ${B}/Biobase_2.50.0.tar.gz; \
    echo "fc0fb1f68f2aed8b314c8347afb2257c  Biobase_2.50.0.tar.gz" | md5sum -c -; \
    curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 -o fastseg_${VERSION}.tar.gz \
        ${F}/fastseg_${VERSION}.tar.gz; \
    echo "4d28777a4abd1649e4a61d39497eb24fd23eff222eee4fe5727742c6d1f0103e  fastseg_${VERSION}.tar.gz" | sha256sum -c -; \
    for pkg in bitops_1.0-7 RCurl_1.98-1.14 BiocGenerics_0.36.1 zlibbioc_1.36.0 \
        S4Vectors_0.28.1 IRanges_2.24.1 XVector_0.30.0 GenomeInfoDbData_1.2.4 \
        GenomeInfoDb_1.26.7 GenomicRanges_1.42.0 Biobase_2.50.0 fastseg_${VERSION}; do \
        R CMD INSTALL "${pkg}.tar.gz"; \
    done; \
    Rscript -e "stopifnot(as.character(packageVersion('fastseg')) == '${VERSION}')"; \
    rm -f /tmp/*.tar.gz

FROM ${BASE}

ARG VERSION=1.60.0

RUN dnf install -y --setopt=install_weak_deps=False \
      R-core \
      readline libcurl pcre2 xz-libs bzip2-libs zlib \
      libgfortran libquadmath libgomp libstdc++ libgcc && \
    dnf clean all && rm -rf /var/cache/dnf

COPY --from=builder /usr/lib64/R/library /usr/lib64/R/library

ENV VERSION=${VERSION}

WORKDIR /workspace
USER root
CMD ["R"]
