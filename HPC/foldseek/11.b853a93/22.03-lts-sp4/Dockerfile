ARG BASE=openeuler/openeuler:22.03-lts-sp4
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG TARGETARCH
ARG VERSION=11.b853a93
ARG RELEASE_TAG=11-b853a93

RUN if [ "$TARGETARCH" = "amd64" ]; then \
        FOLDSEEK_ARCH="avx2"; \
    elif [ "$TARGETARCH" = "arm64" ]; then \
        FOLDSEEK_ARCH="arm64"; \
    else \
        echo "Unsupported architecture: $TARGETARCH" && exit 1; \
    fi && \
    curl -fSL -o /tmp/foldseek.tar.gz \
        https://github.com/steineggerlab/foldseek/releases/download/${RELEASE_TAG}/foldseek-linux-${FOLDSEEK_ARCH}.tar.gz && \
    mkdir -p /opt/foldseek && \
    tar -xzf /tmp/foldseek.tar.gz -C /opt/foldseek --strip-components=1 && \
    rm -f /tmp/foldseek.tar.gz

ENV PATH=/opt/foldseek/bin:$PATH
