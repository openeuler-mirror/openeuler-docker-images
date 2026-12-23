ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=2.6.3
ARG TARGETARCH

RUN dnf install -y \
    ca-certificates \
    curl \
    tar \
    gzip && \
    dnf clean all

RUN set -eux; \
    case "${TARGETARCH}" in \
        amd64) ARCH="x64"; SUFFIX="-baseline" ;; \
        arm64) ARCH="arm64"; SUFFIX="" ;; \
        *) echo "Unsupported architecture: ${TARGETARCH}" >&2; exit 1 ;; \
    esac; \
    curl -fsSL "https://github.com/anomalyco/opencode/releases/download/v${VERSION}/opencode-linux-${ARCH}${SUFFIX}.tar.gz" -o /tmp/opencode.tar.gz; \
    tar -xzf /tmp/opencode.tar.gz -C /usr/local/bin; \
    chmod +x /usr/local/bin/opencode; \
    rm -f /tmp/opencode.tar.gz

WORKDIR /workspace

ENTRYPOINT ["opencode"]

CMD []
