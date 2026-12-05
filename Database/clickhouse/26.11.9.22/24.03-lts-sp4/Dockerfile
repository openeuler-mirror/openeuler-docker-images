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
ARG VERSION=26.11.9.22


WORKDIR /tmp
RUN yum install -y sudo shadow wget && \
    yum clean all

RUN if [ "$TARGETARCH" = "amd64" ]; then \
        BUILDARCH="amd64"; \
    elif [ "$TARGETARCH" = "arm64" ]; then \
        BUILDARCH="arm64"; \
    fi; \
    curl -fSL -o clickhouse.tgz https://github.com/ClickHouse/ClickHouse/releases/download/v${VERSION}-stable/clickhouse-common-static-${VERSION}-${BUILDARCH}.tgz && \
    tar -xzf clickhouse.tgz -C /tmp && \
    /tmp/clickhouse-common-static-${VERSION}/usr/bin/clickhouse install --user clickhouse --group clickhouse && \
    rm -rf /tmp/clickhouse-common-static-${VERSION} /tmp/clickhouse.tgz

COPY config.xml /etc/clickhouse-server/config.d/
COPY entrypoint.sh /entrypoint.sh
RUN chmod 755 /entrypoint.sh && \
    mkdir -p /docker-entrypoint-initdb.d

EXPOSE 9000 8123 9009

ENTRYPOINT ["/entrypoint.sh"]
