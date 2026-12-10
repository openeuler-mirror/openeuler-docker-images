ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=1.88.0

RUN dnf install -y \
      gcc gcc-gfortran make \
      R R-devel \
      readline-devel pcre2-devel libcurl-devel \
      xz-devel bzip2-devel zlib-devel && \
    dnf clean all && rm -rf /var/cache/dnf

RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o /tmp/DNAcopy-${VERSION}.tar.gz \
      https://bioconductor.org/packages/3.24/bioc/src/contrib/DNAcopy_${VERSION}.tar.gz && \
    echo "8c19f2cf9d4d793353a9da8aa94b961b  /tmp/DNAcopy-${VERSION}.tar.gz" | md5sum -c - && \
    R CMD INSTALL /tmp/DNAcopy-${VERSION}.tar.gz && \
    test "$(Rscript -e 'cat(as.character(packageVersion("DNAcopy")))')" = "${VERSION}" && \
    rm -f /tmp/DNAcopy-${VERSION}.tar.gz

FROM ${BASE}

ARG VERSION=1.88.0

RUN dnf install -y \
      R \
      libgfortran libquadmath libgomp libstdc++ libgcc && \
    dnf clean all && rm -rf /var/cache/dnf

COPY --from=builder /usr/lib64/R/library/DNAcopy /usr/lib64/R/library/DNAcopy

ENV VERSION=${VERSION}

WORKDIR /workspace
USER root
CMD ["R"]
