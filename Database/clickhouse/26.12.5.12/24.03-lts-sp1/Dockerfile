ARG BASE=openeuler/openeuler:24.03-lts-sp1
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG TARGETARCH
ARG BUILDARCH
ARG VERSION=26.12.5.12


WORKDIR /tmp
RUN yum install -y sudo shadow wget patch python3 && \
    yum clean all

COPY aarch64.patch /tmp/aarch64.patch
RUN cd /tmp && patch -p1 < aarch64.patch && rm -f aarch64.patch

RUN case "${TARGETARCH:-$(uname -m)}" in \
        amd64|x86_64) BUILDARCH="amd64" ;; \
        arm64|aarch64) BUILDARCH="arm64" ;; \
        *) echo "unsupported architecture: ${TARGETARCH:-$(uname -m)}" >&2; exit 1 ;; \
    esac; \
    curl -fSL --retry 3 --retry-delay 2 -o clickhouse.tgz https://github.com/ClickHouse/ClickHouse/releases/download/v${VERSION}-stable/clickhouse-common-static-${VERSION}-${BUILDARCH}.tgz && \
    tar -xzf clickhouse.tgz -C /tmp && \
    python3 /tmp/patch_rcpc.py /tmp/clickhouse-common-static-${VERSION}/usr/bin/clickhouse && \
    /tmp/clickhouse-common-static-${VERSION}/usr/bin/clickhouse install --user clickhouse --group clickhouse && \
    if [ "$BUILDARCH" = "arm64" ]; then \
        printf '%s\n' '<clickhouse>' '    <skip_binary_checksum_checks>true</skip_binary_checksum_checks>' '</clickhouse>' > /etc/clickhouse-server/config.d/skip-binary-checksum.xml; \
    fi && \
    rm -rf /tmp/clickhouse-common-static-${VERSION} /tmp/clickhouse.tgz /tmp/patch_rcpc.py

COPY config.xml /etc/clickhouse-server/config.d/
COPY entrypoint.sh /entrypoint.sh
RUN chmod 755 /entrypoint.sh && \
    mkdir -p /docker-entrypoint-initdb.d

EXPOSE 9000 8123 9009

ENTRYPOINT ["/entrypoint.sh"]
