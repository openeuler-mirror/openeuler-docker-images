ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=1.22.0

RUN dnf install -y \
      gcc gcc-c++ make \
      diffutils findutils file \
      R R-devel R-Rcpp R-Rcpp-devel \
      readline-devel pcre2-devel libcurl-devel \
      xz-devel bzip2-devel zlib-devel && \
    dnf clean all

RUN cd /tmp && \
    curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 -o metapod_${VERSION}.tar.gz \
        https://bioconductor.org/packages/3.24/bioc/src/contrib/metapod_${VERSION}.tar.gz && \
    echo "0fe076b24f34691ea1af6efe54064365  metapod_${VERSION}.tar.gz" | md5sum -c - && \
    R CMD INSTALL metapod_${VERSION}.tar.gz && \
    Rscript -e "stopifnot(as.character(packageVersion('metapod')) == '${VERSION}')" && \
    rm -f /tmp/metapod_${VERSION}.tar.gz

FROM ${BASE}

ARG VERSION=1.22.0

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
