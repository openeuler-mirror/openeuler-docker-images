ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG TARGETARCH
ARG VERSION=4.56

RUN curl -fSL -o seaweedfs.tar.gz https://github.com/seaweedfs/seaweedfs/releases/download/${VERSION}/linux_${TARGETARCH}.tar.gz && \
    tar -xzf seaweedfs.tar.gz -C /usr/bin weed && \
    rm -f seaweedfs.tar.gz && \
    chmod +x /usr/bin/weed

ENTRYPOINT ["/usr/bin/weed"]
