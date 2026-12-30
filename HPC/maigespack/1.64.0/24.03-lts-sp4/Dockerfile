ARG BASE=openeuler/openeuler:24.03-lts-sp4
ARG VERSION=1.64.0

FROM ${BASE} AS builder
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION

RUN dnf install -y \
      R R-devel \
      gcc gcc-c++ gcc-gfortran make \
      zlib-devel openssl-devel libcurl-devel \
      curl ca-certificates && \
    dnf clean all && rm -rf /var/cache/dnf

ENV R_LIBS=/opt/R/library

RUN mkdir -p /opt/R/library /tmp/build && \
    cd /tmp/build && \
    curl -fSL --connect-timeout 30 --retry 3 -o BiocGenerics_0.46.0.tar.gz https://bioconductor.org/packages/3.17/bioc/src/contrib/BiocGenerics_0.46.0.tar.gz && \
    curl -fSL --connect-timeout 30 --retry 3 -o Biobase_2.60.0.tar.gz https://bioconductor.org/packages/3.17/bioc/src/contrib/Biobase_2.60.0.tar.gz && \
    curl -fSL --connect-timeout 30 --retry 3 -o limma_3.56.2.tar.gz https://bioconductor.org/packages/3.17/bioc/src/contrib/limma_3.56.2.tar.gz && \
    curl -fSL --connect-timeout 30 --retry 3 -o marray_1.78.0.tar.gz https://bioconductor.org/packages/3.17/bioc/src/contrib/marray_1.78.0.tar.gz && \
    curl -fSL --connect-timeout 30 --retry 3 -o graph_1.78.0.tar.gz https://bioconductor.org/packages/3.17/bioc/src/contrib/graph_1.78.0.tar.gz && \
    curl -fSL --connect-timeout 30 --retry 3 -o convert_1.76.0.tar.gz https://bioconductor.org/packages/3.17/bioc/src/contrib/convert_1.76.0.tar.gz && \
    curl -fSL --connect-timeout 30 --retry 3 -o maigesPack_1.64.0.tar.gz https://bioconductor.org/packages/3.17/bioc/src/contrib/maigesPack_1.64.0.tar.gz && \
    printf '%s  %s\n' \
      619aadefdba5c7cebac0136ada0fb42a BiocGenerics_0.46.0.tar.gz \
      7e427b98c2208f6c1c81cf4ec64caffc Biobase_2.60.0.tar.gz \
      4b1df28cbb7c38b621db2ee3c42e6cc8 limma_3.56.2.tar.gz \
      3dc5ce3be06cf55e1e4c95f77f2acce0 marray_1.78.0.tar.gz \
      cb2a06b2f76d5d7e1829110a2cac0790 graph_1.78.0.tar.gz \
      bd45e86f579302d2cc0e0418ba7ee45b convert_1.76.0.tar.gz \
      118a586912fcef7e97526e4b2d142729 maigesPack_1.64.0.tar.gz | md5sum -c - && \
    R CMD INSTALL -l /opt/R/library BiocGenerics_0.46.0.tar.gz && \
    R CMD INSTALL -l /opt/R/library Biobase_2.60.0.tar.gz && \
    R CMD INSTALL -l /opt/R/library limma_3.56.2.tar.gz && \
    R CMD INSTALL -l /opt/R/library marray_1.78.0.tar.gz && \
    R CMD INSTALL -l /opt/R/library graph_1.78.0.tar.gz && \
    R CMD INSTALL -l /opt/R/library convert_1.76.0.tar.gz && \
    R CMD INSTALL -l /opt/R/library maigesPack_1.64.0.tar.gz && \
    Rscript -e "stopifnot(as.character(packageVersion('maigesPack')) == '${VERSION}')" && \
    rm -rf /tmp/build

FROM ${BASE}
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

RUN dnf install -y R && \
    dnf clean all && rm -rf /var/cache/dnf

COPY --from=builder /opt/R/library /opt/R/library

ENV R_LIBS=/opt/R/library

WORKDIR /workspace
USER root
CMD ["/bin/bash"]
