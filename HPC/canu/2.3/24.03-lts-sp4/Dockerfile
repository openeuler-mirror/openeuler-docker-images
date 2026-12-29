ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder
ARG VERSION=2.3
RUN dnf install -y \
      gcc gcc-c++ make git pkgconf \
      perl \
      zlib-devel bzip2-devel xz-devel \
      openssl-devel libcurl-devel \
      curl tar xz && \
    if [ "$(uname -m)" = "aarch64" ]; then dnf install -y boost-devel; fi && \
    dnf clean all
RUN curl -fSL --connect-timeout 60 --retry 5 --retry-delay 5 \
      -o /tmp/canu-${VERSION}.tar.xz \
      https://github.com/marbl/canu/releases/download/v${VERSION}/canu-${VERSION}.tar.xz && \
    echo "ecb071943cde722152deb861d4ab897090f00b227fd0b261592e1e3fdd3e3e1a  /tmp/canu-${VERSION}.tar.xz" | sha256sum -c - && \
    tar -xJf /tmp/canu-${VERSION}.tar.xz -C /tmp && \
    rm -f /tmp/canu-${VERSION}.tar.xz && \
    cd /tmp/canu-${VERSION}/src && \
    if [ "$(uname -m)" = "aarch64" ]; then \
      mkdir -p /usr/local/boost-include && \
      ln -sfn /usr/include/boost /usr/local/boost-include/boost && \
      make -j"$(nproc)" BOOST=/usr/local/boost-include; \
    else \
      make -j"$(nproc)"; \
    fi && \
    mkdir -p /usr/local/canu && \
    cp -a /tmp/canu-${VERSION}/build/. /usr/local/canu/ && \
    rm -rf /tmp/canu-${VERSION}

FROM ${BASE}
ARG VERSION=2.3
RUN dnf install -y \
      perl java-1.8.0-openjdk-headless samtools \
      zlib bzip2-libs xz-libs \
      openssl-libs libcurl && \
    dnf clean all
COPY --from=builder /usr/local/canu /usr/local/canu
ENV PATH=/usr/local/canu/bin:$PATH
WORKDIR /data
USER root
CMD ["/bin/bash"]
