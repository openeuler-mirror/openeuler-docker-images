ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=2.17.2

RUN dnf install -y \
      gcc gcc-c++ make \
      perl \
      zlib-devel \
      curl tar gzip findutils && \
    dnf clean all

WORKDIR /opt/kraken2-src

RUN curl -fSL --connect-timeout 30 --max-time 300 --retry 3 --retry-delay 5 \
      -o kraken2.tar.gz \
      https://github.com/DerrickWood/kraken2/archive/refs/tags/${VERSION}.tar.gz && \
    echo "84ff95cd6d8a4c9e93ab6bf1d9b3892099baaefb0277bcf2edc3eb4948566035  kraken2.tar.gz" | sha256sum -c - && \
    tar -xzf kraken2.tar.gz --strip-components=1 && \
    rm -f kraken2.tar.gz && \
    printf '%s' "${VERSION}" > VERSION && \
    sh ./install_kraken2.sh /opt/kraken2

FROM ${BASE}

ARG VERSION=2.17.2

RUN dnf install -y \
      perl \
      wget rsync \
      tar gzip bzip2 xz \
      findutils sed gawk \
      libstdc++ libgomp zlib && \
    dnf clean all

COPY --from=builder /opt/kraken2 /opt/kraken2
COPY --from=builder /opt/kraken2-src/LICENSE /usr/local/share/licenses/kraken2/LICENSE

RUN ln -sf /opt/kraken2/kraken2 /usr/local/bin/kraken2 && \
    ln -sf /opt/kraken2/kraken2-build /usr/local/bin/kraken2-build && \
    ln -sf /opt/kraken2/kraken2-inspect /usr/local/bin/kraken2-inspect && \
    ln -sf /opt/kraken2/k2 /usr/local/bin/k2

ENV VERSION=${VERSION}

WORKDIR /workspace
USER root

CMD ["kraken2", "--help"]
