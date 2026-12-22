ARG BASE=openeuler/openeuler:24.03-lts-sp4

FROM ${BASE} AS builder
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=2.14.0
ARG TARGETARCH

RUN dnf install -y \
        curl xz && \
    dnf clean all

RUN case "${TARGETARCH:-$(uname -m)}" in \
        amd64|x86_64) arch=x86_64 ;; \
        arm64|aarch64) arch=aarch64 ;; \
        *) echo "unsupported architecture: ${TARGETARCH:-$(uname -m)}" >&2; exit 1 ;; \
    esac && \
    artifact="salmon-cli-${arch}-unknown-linux-gnu.tar.xz" && \
    cd /tmp && \
    curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 --max-time 300 \
        -o "${artifact}" \
        "https://github.com/COMBINE-lab/salmon/releases/download/v${VERSION}/${artifact}" && \
    curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 --max-time 60 \
        -o "${artifact}.sha256" \
        "https://github.com/COMBINE-lab/salmon/releases/download/v${VERSION}/${artifact}.sha256" && \
    sha256sum -c "${artifact}.sha256" && \
    tar -xJf "${artifact}" && \
    mkdir -p /opt/salmon/bin /opt/salmon/licenses && \
    install -m 0755 "salmon-cli-${arch}-unknown-linux-gnu/salmon" /opt/salmon/bin/salmon && \
    install -m 0644 "salmon-cli-${arch}-unknown-linux-gnu/LICENSE" /opt/salmon/licenses/LICENSE && \
    rm -rf /tmp/salmon-cli-*

FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

COPY --from=builder /opt/salmon /opt/salmon

ENV PATH=/opt/salmon/bin:$PATH

RUN salmon --version

WORKDIR /workspace

USER root

ENTRYPOINT ["salmon"]
CMD ["--help"]
