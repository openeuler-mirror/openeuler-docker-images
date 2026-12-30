ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=1.0.1
ARG LDC_VERSION=1.32.0

RUN dnf install -y \
      gcc gcc-c++ make \
      zlib-devel lz4-devel \
      curl ca-certificates tar xz && \
    dnf clean all && \
    rm -rf /var/cache/dnf

RUN set -eux; \
    ARCH="$(uname -m)"; \
    curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o /tmp/ldc2.tar.xz \
      "https://github.com/ldc-developers/ldc/releases/download/v${LDC_VERSION}/ldc2-${LDC_VERSION}-linux-${ARCH}.tar.xz"; \
    mkdir -p /opt/ldc; \
    tar -xJf /tmp/ldc2.tar.xz -C /opt/ldc --strip-components=1; \
    rm -f /tmp/ldc2.tar.xz; \
    curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o /tmp/sambamba.tar.gz \
      "https://github.com/biod/sambamba/archive/refs/tags/v${VERSION}.tar.gz"; \
    mkdir -p /build/sambamba; \
    tar -xzf /tmp/sambamba.tar.gz -C /build/sambamba --strip-components=1; \
    rm -f /tmp/sambamba.tar.gz; \
    cd /build/sambamba; \
    PATH="/opt/ldc/bin:${PATH}" LIBRARY_PATH="/opt/ldc/lib" make -j"$(nproc)" release; \
    install -m 0755 "bin/sambamba-${VERSION}" /usr/local/bin/sambamba; \
    install -Dm0644 LICENSE /usr/local/share/licenses/sambamba/LICENSE; \
    /usr/local/bin/sambamba --version

FROM ${BASE}

RUN dnf install -y \
      lz4 zlib && \
    dnf clean all && \
    rm -rf /var/cache/dnf

COPY --from=builder /usr/local/bin/sambamba /usr/local/bin/sambamba
COPY --from=builder /usr/local/share/licenses/sambamba/LICENSE /usr/local/share/licenses/sambamba/LICENSE

WORKDIR /workspace

USER root

CMD ["/bin/bash"]
