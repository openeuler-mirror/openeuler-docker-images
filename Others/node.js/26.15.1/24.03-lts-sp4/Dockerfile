ARG BASE=openeuler/openeuler:24.03-lts-sp4
ARG VERSION=26.15.1

FROM ${BASE} AS builder
ARG VERSION
ARG TARGETARCH

RUN dnf install -y \
      curl tar gzip ca-certificates && \
    dnf clean all && rm -rf /var/cache/dnf

RUN case "${TARGETARCH}" in \
        amd64) NODE_ARCH=x64 ;; \
        arm64) NODE_ARCH=arm64 ;; \
        *) echo "Unsupported TARGETARCH: ${TARGETARCH}" >&2; exit 1 ;; \
    esac && \
    curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o /tmp/node-v${VERSION}-linux-${NODE_ARCH}.tar.gz \
      "https://nodejs.org/download/release/v${VERSION}/node-v${VERSION}-linux-${NODE_ARCH}.tar.gz" && \
    curl -fSL --connect-timeout 30 --max-time 120 --retry 3 --retry-delay 5 \
      -o /tmp/SHASUMS256.txt \
      "https://nodejs.org/download/release/v${VERSION}/SHASUMS256.txt" && \
    cd /tmp && \
    sha256sum --check --ignore-missing SHASUMS256.txt && \
    tar -xzf node-v${VERSION}-linux-${NODE_ARCH}.tar.gz -C /usr/local && \
    mv /usr/local/node-v${VERSION}-linux-${NODE_ARCH} /usr/local/node && \
    rm -f /tmp/node-v${VERSION}-linux-${NODE_ARCH}.tar.gz /tmp/SHASUMS256.txt

FROM ${BASE}
ARG VERSION

RUN dnf install -y \
      libatomic ca-certificates && \
    dnf clean all && rm -rf /var/cache/dnf

COPY --from=builder /usr/local/node /usr/local/node

RUN ln -sf /usr/local/node/bin/node /usr/local/bin/node && \
    ln -sf /usr/local/node/bin/npm /usr/local/bin/npm && \
    ln -sf /usr/local/node/bin/npx /usr/local/bin/npx

ENV PATH=/usr/local/node/bin:${PATH}
WORKDIR /root
USER root
