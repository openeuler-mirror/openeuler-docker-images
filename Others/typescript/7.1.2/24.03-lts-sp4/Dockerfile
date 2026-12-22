ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=7.1.2
ARG TARGETARCH

RUN dnf install -y curl tar gzip && \
    dnf clean all

RUN case "${TARGETARCH}" in \
      amd64) TS_ARCH=x64; TS_SHA256=aebf2043dea481bfe914e5c5243c3cd988ab3b390a412340de0f96583938e866 ;; \
      arm64) TS_ARCH=arm64; TS_SHA256=4a04ab4ee5df406b2de7fa09e8c32bdb6992d759cb7d646e176e19bbd8f2d7ea ;; \
      *) echo "Unsupported architecture: ${TARGETARCH}" >&2; exit 1 ;; \
    esac && \
    mkdir -p /opt/typescript/lib/node_modules/typescript \
      /opt/typescript/lib/node_modules/@typescript/typescript-linux-${TS_ARCH} && \
    curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o /tmp/typescript.tgz \
      https://github.com/microsoft/TypeScript/releases/download/v${VERSION}/typescript.tgz && \
    curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o /tmp/typescript-linux-${TS_ARCH}.tgz \
      https://github.com/microsoft/TypeScript/releases/download/v${VERSION}/typescript-linux-${TS_ARCH}.tgz && \
    echo "872601793d27fede54afa4842ee90c697f2c7406e08481a67b78ed0e8474a79a  /tmp/typescript.tgz" | sha256sum -c - && \
    echo "${TS_SHA256}  /tmp/typescript-linux-${TS_ARCH}.tgz" | sha256sum -c - && \
    tar -xzf /tmp/typescript.tgz \
      -C /opt/typescript/lib/node_modules/typescript --strip-components=1 && \
    tar -xzf /tmp/typescript-linux-${TS_ARCH}.tgz \
      -C /opt/typescript/lib/node_modules/@typescript/typescript-linux-${TS_ARCH} --strip-components=1 && \
    rm -f /tmp/typescript.tgz /tmp/typescript-linux-${TS_ARCH}.tgz

FROM ${BASE}

RUN dnf install -y nodejs npm && \
    dnf clean all

COPY --from=builder /opt/typescript/lib/node_modules /usr/local/lib/node_modules

RUN ln -s ../lib/node_modules/typescript/bin/tsc /usr/local/bin/tsc

USER root
WORKDIR /workspace

CMD ["bash"]
