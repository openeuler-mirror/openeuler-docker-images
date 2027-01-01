ARG BASE=openeuler/openeuler:24.03-lts-sp5
FROM ${BASE}
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)
ARG VERSION=2.4.0
ARG TARGETARCH

RUN dnf install -y \
      java-21-openjdk-headless \
      wget coreutils \
      gettext jemalloc snappy \
      shadow-utils util-linux hostname \
    && dnf clean all \
    && rm -rf /var/cache/dnf/*

ENV GOSU_VERSION=1.11
RUN wget -nv --connect-timeout=30 --tries=3 -O /usr/local/bin/gosu "https://github.com/tianon/gosu/releases/download/${GOSU_VERSION}/gosu-${TARGETARCH}" && \
    chmod +x /usr/local/bin/gosu && \
    gosu nobody true

ENV FLINK_TGZ_URL=https://dlcdn.apache.org/flink/flink-${VERSION}/flink-${VERSION}-bin-scala_2.12.tgz
ENV FLINK_HOME=/opt/flink
ENV PATH=/opt/flink/bin:$PATH

RUN groupadd -r flink && \
    useradd -r -g flink -d $FLINK_HOME -s /sbin/nologin flink

WORKDIR $FLINK_HOME

RUN set -ex && \
    wget -nv --connect-timeout=30 --tries=3 -O flink.tgz "$FLINK_TGZ_URL" && \
    wget -nv --connect-timeout=30 --tries=3 -O flink.tgz.sha512 "${FLINK_TGZ_URL}.sha512" && \
    echo "$(cut -d' ' -f1 flink.tgz.sha512)  flink.tgz" | sha512sum -c - && \
    tar -xf flink.tgz --strip-components=1 && \
    rm -f flink.tgz flink.tgz.sha512 && \
    /bin/bash "$FLINK_HOME/bin/config-parser-utils.sh" "${FLINK_HOME}/conf" "${FLINK_HOME}/bin" "${FLINK_HOME}/lib" \
        "-repKV" "rest.address,localhost,0.0.0.0" \
        "-repKV" "rest.bind-address,localhost,0.0.0.0" \
        "-repKV" "jobmanager.bind-host,localhost,0.0.0.0" \
        "-repKV" "taskmanager.bind-host,localhost,0.0.0.0" \
        "-rmKV" "taskmanager.host=localhost" && \
    chown -R flink:flink .

COPY docker-entrypoint.sh /
RUN chmod +x /docker-entrypoint.sh
ENTRYPOINT ["/docker-entrypoint.sh"]
EXPOSE 6123 8081
CMD ["help"]
