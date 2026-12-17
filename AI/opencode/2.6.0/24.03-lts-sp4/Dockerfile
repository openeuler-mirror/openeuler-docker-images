ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=2.6.0

RUN dnf install -y \
    curl \
    tar \
    gzip \
    ca-certificates \
    libstdc++ && \
    dnf clean all

RUN ARCH="$(uname -m)" && \
    case "$ARCH" in \
        x86_64)  ASSET="opencode-linux-x64-baseline.tar.gz" ;; \
        aarch64) ASSET="opencode-linux-arm64.tar.gz" ;; \
        *) echo "Unsupported architecture: $ARCH" >&2; exit 1 ;; \
    esac && \
    curl -fsSL "https://github.com/anomalyco/opencode/releases/download/v${VERSION}/${ASSET}" -o /tmp/opencode.tar.gz && \
    tar -xzf /tmp/opencode.tar.gz -C /usr/local/bin && \
    chmod +x /usr/local/bin/opencode && \
    rm -f /tmp/opencode.tar.gz

WORKDIR /workspace

ENTRYPOINT ["opencode"]

CMD []
