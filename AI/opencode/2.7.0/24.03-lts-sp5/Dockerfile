ARG BASE=openeuler/openeuler:24.03-lts-sp5
FROM ${BASE} AS builder
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=2.7.0
ARG TARGETARCH
RUN set -eux; \
    case "${TARGETARCH}" in \
        amd64) OPENCODE_ARCH="x64-baseline" ;; \
        arm64) OPENCODE_ARCH="arm64" ;; \
        *) echo "Unsupported architecture: ${TARGETARCH}" >&2; exit 1 ;; \
    esac; \
    mkdir -p /out; \
    FILENAME="opencode-linux-${OPENCODE_ARCH}.tar.gz"; \
    curl -fsSL --connect-timeout 30 --retry 3 --retry-delay 2 \
        "https://github.com/anomalyco/opencode/releases/download/v${VERSION}/${FILENAME}" \
        -o "/tmp/${FILENAME}"; \
    curl -fsSL --connect-timeout 30 --retry 3 --retry-delay 2 \
        "https://github.com/anomalyco/opencode/releases/download/v${VERSION}/SHA256SUMS" \
        -o /tmp/SHA256SUMS; \
    (cd /tmp && grep " ${FILENAME}$" SHA256SUMS | sha256sum -c -); \
    tar -xzf "/tmp/${FILENAME}" -C /out; \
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
