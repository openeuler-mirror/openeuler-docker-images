ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=2.6.4
ARG TARGETARCH

RUN dnf install -y \
    ca-certificates \
    curl \
    tar \
    gzip \
    libgcc \
    libstdc++ && \
    dnf clean all

RUN set -eux; \
    case "${TARGETARCH}" in \
        amd64) ASSET="opencode-linux-x64-baseline.tar.gz" ;; \
        arm64) ASSET="opencode-linux-arm64.tar.gz" ;; \
        *) echo "Unsupported architecture: ${TARGETARCH}"; exit 1 ;; \
    esac; \
    curl -fsSL -o /tmp/opencode.tar.gz "https://github.com/anomalyco/opencode/releases/download/v${VERSION}/${ASSET}"; \
    tar -xzf /tmp/opencode.tar.gz -C /usr/local/bin; \
    rm -f /tmp/opencode.tar.gz; \
    opencode --version

WORKDIR /workspace

ENTRYPOINT ["opencode"]

CMD []
