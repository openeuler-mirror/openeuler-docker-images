ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=4.2.0
ARG TARGETARCH
ARG BUILDARCH
RUN if [ "$TARGETARCH" = "amd64" ]; then \
        BUILDARCH="x64"; \
    elif [ "$TARGETARCH" = "arm64" ]; then \
        BUILDARCH="arm64"; \
    fi; \
    curl -fSL -o doris.tar.gz https://apache-doris-downloads.oss-accelerate.aliyuncs.com/apache-doris-${VERSION}-bin-${BUILDARCH}.tar.gz && \
    mkdir -p /usr/local/bin && \
    tar -zxf doris.tar.gz -C /usr/local/ --strip-components=1
