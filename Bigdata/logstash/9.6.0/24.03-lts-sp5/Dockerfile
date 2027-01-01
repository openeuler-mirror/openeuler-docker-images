ARG BASE=openeuler/openeuler:24.03-lts-sp5
ARG VERSION=9.6.0

FROM ${BASE}
USER root
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG TARGETARCH
ARG BUILDARCH
ARG VERSION

RUN dnf install -y \
      shadow procps-ng findutils tar gzip which \
      openssl curl && \
    dnf clean all
RUN groupadd -r logstash && \
    useradd -r -g logstash -d /usr/share/logstash -M logstash

RUN if [ "$TARGETARCH" = "amd64" ]; then \
        BUILDARCH="x86_64"; \
    elif [ "$TARGETARCH" = "arm64" ]; then \
        BUILDARCH="aarch64"; \
    fi; \
    curl --connect-timeout 30 --retry 3 --retry-delay 5 -fsSL --output /tmp/logstash.tar.gz https://artifacts.elastic.co/downloads/logstash/logstash-${VERSION}-linux-${BUILDARCH}.tar.gz

WORKDIR /usr/share/logstash
RUN tar -zxf /tmp/logstash.tar.gz -C /usr/share/logstash --strip-components=1 && \
    chown --recursive logstash:logstash /usr/share/logstash/ && \
    chown -R logstash:root /usr/share/logstash && \
    chmod -R g=u /usr/share/logstash && \
    mkdir /licenses/ && \
    mv /usr/share/logstash/NOTICE.TXT /licenses/NOTICE.TXT && \
    mv /usr/share/logstash/LICENSE.txt /licenses/LICENSE.txt && \
    find /usr/share/logstash -type d -exec chmod g+s {} \; && \
    ln -s /usr/share/logstash /opt/logstash


ENV ELASTIC_CONTAINER true
ENV PATH=/usr/share/logstash/bin:$PATH
ENV LANG=C.UTF-8 LC_ALL=C.UTF-8

COPY entrypoint.sh /usr/local/bin/
COPY config/logstash-full.yml config/logstash.yml
COPY config/pipelines.yml config/log4j2.properties config/log4j2.file.properties config/
COPY config/default.conf pipeline/logstash.conf
COPY --from=elastic/logstash:9.6.0 /usr/local/bin/env2yaml /usr/local/bin/env2yaml
COPY --from=elastic/logstash:9.6.0 /usr/share/logstash/env2yaml /usr/share/logstash/env2yaml

RUN chown --recursive logstash:root config/ pipeline/ /usr/share/logstash/env2yaml
RUN chmod 0755 /usr/local/bin/entrypoint.sh && \
    chmod 0755 /usr/local/bin/env2yaml

USER logstash
EXPOSE 9600 5044
HEALTHCHECK --interval=30s --timeout=10s --start-period=90s --retries=3 \
    CMD curl -fsS http://localhost:9600/_node/stats >/dev/null || exit 1
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
