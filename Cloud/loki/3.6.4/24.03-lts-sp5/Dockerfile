ARG BASE=openeuler/openeuler:24.03-lts-sp5
FROM ${BASE} AS builder

ARG TARGETARCH
ARG VERSION=3.6.4

RUN dnf install -y unzip && \
    dnf clean all

RUN curl -fSL --connect-timeout 30 --retry 3 --output /tmp/SHA256SUMS https://github.com/grafana/loki/releases/download/v${VERSION}/SHA256SUMS && \
    curl -fSL --connect-timeout 30 --retry 3 --output /tmp/logcli-linux-${TARGETARCH}.zip https://github.com/grafana/loki/releases/download/v${VERSION}/logcli-linux-${TARGETARCH}.zip && \
    curl -fSL --connect-timeout 30 --retry 3 --output /tmp/loki-linux-${TARGETARCH}.zip https://github.com/grafana/loki/releases/download/v${VERSION}/loki-linux-${TARGETARCH}.zip && \
    curl -fSL --connect-timeout 30 --retry 3 --output /tmp/promtail-linux-${TARGETARCH}.zip https://github.com/grafana/loki/releases/download/v${VERSION}/promtail-linux-${TARGETARCH}.zip && \
    cd /tmp && \
    grep -E " (logcli|loki|promtail)-linux-${TARGETARCH}\.zip$" SHA256SUMS | sha256sum -c - && \
    unzip logcli-linux-${TARGETARCH}.zip && mv logcli-linux-${TARGETARCH} /usr/local/bin/logcli && \
    unzip loki-linux-${TARGETARCH}.zip && mv loki-linux-${TARGETARCH} /usr/local/bin/loki && \
    unzip promtail-linux-${TARGETARCH}.zip && mv promtail-linux-${TARGETARCH} /usr/local/bin/promtail && \
    rm -rf /tmp/loki-linux-${TARGETARCH}.zip /tmp/promtail-linux-${TARGETARCH}.zip /tmp/logcli-linux-${TARGETARCH}.zip /tmp/SHA256SUMS

FROM ${BASE}

RUN dnf install -y shadow-utils && \
    dnf clean all

COPY --from=builder /usr/local/bin/loki /usr/local/bin/loki
COPY --from=builder /usr/local/bin/logcli /usr/local/bin/logcli
COPY --from=builder /usr/local/bin/promtail /usr/local/bin/promtail
COPY local-config.yaml /etc/loki/local-config.yaml

RUN groupadd -r loki && \
    useradd -r -g loki -M -s /sbin/nologin loki && \
    mkdir -p /loki/rules /loki/rules-temp && \
    chown -R loki:loki /etc/loki /loki

USER loki
EXPOSE 3100
HEALTHCHECK --interval=30s --timeout=5s --start-period=60s --retries=3 CMD curl -fsS http://127.0.0.1:3100/ready || exit 1
ENTRYPOINT [ "loki" ]
CMD ["-config.file=/etc/loki/local-config.yaml"]
