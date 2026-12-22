ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG TARGETARCH
ARG VERSION=3.12.4
ENV INFLUXDB_URL=https://dl.influxdata.com/influxdb/releases/influxdb3-core-${VERSION}_linux_${TARGETARCH}.tar.gz

WORKDIR /influxdb
RUN curl -fSL -o influxdb.tar.gz ${INFLUXDB_URL} && \
    tar -zxf influxdb.tar.gz -C /influxdb --strip-components=1 && \
    rm influxdb.tar.gz

RUN ln -sf /influxdb/influxdb3 /usr/bin/influxdb3

CMD ["/usr/bin/influxdb3", "serve", "--node-id", "host01", "--object-store", "file", "--data-dir", "~/.influxdb3" ]
