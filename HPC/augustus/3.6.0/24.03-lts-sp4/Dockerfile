ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=3.6.0

RUN dnf install -y \
      gcc gcc-c++ make \
      boost-devel zlib-devel && \
    dnf clean all

RUN curl -fSL --connect-timeout 30 --retry 3 \
      -o /tmp/augustus-${VERSION}.tar.gz \
      https://github.com/Gaius-Augustus/Augustus/releases/download/v${VERSION}/augustus-${VERSION}.tar.gz && \
    mkdir -p /opt/augustus-src && \
    tar -xzf /tmp/augustus-${VERSION}.tar.gz -C /opt/augustus-src --strip-components=1 && \
    rm -f /tmp/augustus-${VERSION}.tar.gz && \
    make -C /opt/augustus-src -j$(nproc) augustus COMPGENEPRED=false && \
    make -C /opt/augustus-src install INSTALLDIR=/opt/augustus && \
    rm -rf /opt/augustus-src

FROM ${BASE}

RUN dnf install -y \
      boost-iostreams perl && \
    dnf clean all

COPY --from=builder /opt/augustus /opt/augustus

ENV AUGUSTUS_CONFIG_PATH=/opt/augustus/config
ENV PATH=/opt/augustus/bin:/opt/augustus/scripts:${PATH}

WORKDIR /workspace
USER root
CMD ["/bin/bash"]
