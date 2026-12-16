FROM openeuler/openeuler:24.03-lts-sp4 AS builder

ARG VERSION=2.0.4
ARG NODE_VERSION=22.23.2
ARG NPM_VERSION=11.4.2
ARG ESBUILD_VERSION=0.28.2

RUN dnf install -y \
      python3 make gcc-c++ \
      ca-certificates curl tar xz \
    && dnf clean all

RUN ARCH="$(uname -m)"; \
    case "$ARCH" in \
      x86_64) NODE_ARCH="x64" ;; \
      aarch64) NODE_ARCH="arm64" ;; \
      *) echo "Unsupported architecture: $ARCH" >&2; exit 1 ;; \
    esac; \
    NODE_TARBALL="node-v${NODE_VERSION}-linux-${NODE_ARCH}.tar.xz"; \
    curl -fsSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      "https://nodejs.org/dist/v${NODE_VERSION}/${NODE_TARBALL}" -o "/tmp/${NODE_TARBALL}" && \
    curl -fsSL --connect-timeout 30 --max-time 120 --retry 3 --retry-delay 5 \
      "https://nodejs.org/dist/v${NODE_VERSION}/SHASUMS256.txt" -o /tmp/SHASUMS256.txt && \
    (cd /tmp && grep " ${NODE_TARBALL}$" SHASUMS256.txt | sha256sum -c -) && \
    mkdir -p /opt/node && \
    tar -xJf "/tmp/${NODE_TARBALL}" -C /opt/node --strip-components=1 && \
    rm -f "/tmp/${NODE_TARBALL}" /tmp/SHASUMS256.txt

ENV PATH="/opt/node/bin:${PATH}" \
    NPM_CONFIG_AUDIT=false \
    NPM_CONFIG_FUND=false

RUN npm install -g "npm@${NPM_VERSION}" --no-audit --no-fund

RUN curl -fsSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      "https://github.com/TencentCloud/TencentDB-Agent-Memory/archive/refs/tags/v${VERSION}.tar.gz" -o /tmp/source.tar.gz && \
    mkdir -p /app && \
    tar -xzf /tmp/source.tar.gz --strip-components=2 -C /app "TencentDB-Agent-Memory-${VERSION}/MemoryCore" && \
    rm -f /tmp/source.tar.gz

WORKDIR /app

RUN node -e " \
      const fs=require('fs'); \
      const p=JSON.parse(fs.readFileSync('package.json','utf8')); \
      delete p.peerDependencies; \
      delete p.peerDependenciesMeta; \
      p.overrides=Object.assign({},p.overrides,{ \
        '@jimp/config-typescript':'npm:dotenv@latest' \
      }); \
      fs.writeFileSync('package.json',JSON.stringify(p,null,2)); \
    "

RUN npm install \
      --omit=dev \
      --omit=optional \
      --ignore-scripts \
      --legacy-peer-deps \
      --no-audit \
      --no-fund && \
    npm install \
      --no-save \
      --omit=dev \
      --ignore-scripts \
      --no-audit \
      --no-fund \
      "esbuild@${ESBUILD_VERSION}"

FROM openeuler/openeuler:24.03-lts-sp4 AS runtime

RUN dnf install -y \
      ca-certificates curl \
    && dnf clean all

WORKDIR /app

COPY --from=builder /opt/node/bin/node /usr/local/bin/node
COPY --from=builder /app /app

RUN mkdir -p /data/tdai-memory /data/config

ENV NODE_ENV=production \
    TDAI_GATEWAY_CONFIG=/data/config/tdai-gateway.yaml \
    TDAI_GATEWAY_HOST=0.0.0.0 \
    TDAI_DATA_DIR=/data/tdai-memory \
    NODE_OPTIONS="--max-old-space-size=1536"

EXPOSE 8420

USER root

HEALTHCHECK --interval=30s --timeout=5s --retries=3 --start-period=30s \
    CMD curl -fsS http://127.0.0.1:${TDAI_GATEWAY_PORT:-8420}/health | grep -q '"status":"ok"' || exit 1

ENTRYPOINT ["node", "--import", "tsx", "src/gateway/server.ts"]
