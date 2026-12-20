ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG TARGETARCH
ARG BUILDARCH
ARG VERSION=26.12.1.2964


WORKDIR /tmp
RUN yum install -y sudo shadow wget patch && \
    yum clean all

COPY aarch64.patch /tmp/aarch64.patch
RUN cd /tmp && patch -p1 < aarch64.patch && rm -f aarch64.patch

RUN if [ "$TARGETARCH" = "amd64" ]; then \
        BUILDARCH="amd64"; \
    elif [ "$TARGETARCH" = "arm64" ]; then \
        BUILDARCH="arm64"; \
    fi; \
    curl -fSL -o clickhouse.tgz https://github.com/ClickHouse/ClickHouse/releases/download/v${VERSION}-stable/clickhouse-common-static-${VERSION}-${BUILDARCH}.tgz && \
    tar -xzf clickhouse.tgz -C /tmp && \
    python3 /tmp/patch_rcpc.py /tmp/clickhouse-common-static-${VERSION}/usr/bin/clickhouse && \
    /tmp/clickhouse-common-static-${VERSION}/usr/bin/clickhouse install --user clickhouse --group clickhouse && \
    if [ "$TARGETARCH" = "arm64" ]; then \
        printf '%s\n' '<clickhouse>' '    <skip_binary_checksum_checks>true</skip_binary_checksum_checks>' '</clickhouse>' > /etc/clickhouse-server/config.d/skip-binary-checksum.xml; \
    fi && \
    rm -rf /tmp/clickhouse-common-static-${VERSION} /tmp/clickhouse.tgz /tmp/patch_rcpc.py

COPY config.xml /etc/clickhouse-server/config.d/
COPY entrypoint.sh /entrypoint.sh
RUN chmod 755 /entrypoint.sh && \
    mkdir -p /docker-entrypoint-initdb.d

EXPOSE 9000 8123 9009

ENTRYPOINT ["/entrypoint.sh"]
