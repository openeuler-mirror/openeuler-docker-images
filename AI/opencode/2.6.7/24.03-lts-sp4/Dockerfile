ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=2.6.7
ARG BUN_VERSION=1.4.4
ARG TARGETARCH
RUN set -eux; \
    case "${TARGETARCH}" in \
        amd64) BUN_ARCH="x64-baseline"; OPENCODE_TARGET="linux-x64-baseline" ;; \
        arm64) BUN_ARCH="aarch64"; OPENCODE_TARGET="linux-arm64" ;; \
        *) echo "Unsupported architecture: ${TARGETARCH}" >&2; exit 1 ;; \
    esac; \
    mkdir -p /out; \
    curl -fsSL "https://github.com/oven-sh/bun/releases/download/bun-v${BUN_VERSION}/bun-linux-${BUN_ARCH}.zip" -o /tmp/bun.zip; \
    python3 -m zipfile -e /tmp/bun.zip /tmp/bun; \
    chmod 0755 "/tmp/bun/bun-linux-${BUN_ARCH}/bun"; \
    ln -s "/tmp/bun/bun-linux-${BUN_ARCH}/bun" /usr/local/bin/bun; \
    curl -fsSL "https://github.com/anomalyco/opencode/archive/refs/tags/v${VERSION}.tar.gz" -o /tmp/opencode.tar.gz; \
    tar -xzf /tmp/opencode.tar.gz -C /tmp; \
    cd "/tmp/opencode-${VERSION}"; \
    bun install --frozen-lockfile --ignore-scripts; \
    bun run --cwd packages/core fix-node-pty; \
    cd packages/cli; \
    OPENCODE_CHANNEL=latest OPENCODE_VERSION="${VERSION}" OPENCODE_TARGET="${OPENCODE_TARGET}" bun run build -- --skip-web-ui --skip-install; \
    cp "dist/cli-${OPENCODE_TARGET}/bin/opencode" /out/opencode; \
    chmod 0755 /out/opencode

FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

COPY --from=builder /out/opencode /usr/local/bin/opencode
RUN ln -s opencode /usr/local/bin/opencode2 && opencode --version && opencode2 --version

WORKDIR /workspace

ENTRYPOINT ["opencode"]

CMD []
