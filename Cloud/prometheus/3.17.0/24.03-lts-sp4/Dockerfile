ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG TARGETARCH
ARG VERSION=3.17.0

RUN yum -y install shadow-utils && yum clean all && \
    curl -fSL --output prometheus.tar.gz https://github.com/prometheus/prometheus/releases/download/v${VERSION}/prometheus-${VERSION}.linux-${TARGETARCH}.tar.gz && \
    mkdir /prometheus && tar -zxvf prometheus.tar.gz -C /prometheus --strip-components 1 && \
    rm -f prometheus.tar.gz

RUN mkdir -p /etc/prometheus/ /usr/share/prometheus/                                    && \
    mv /prometheus/prometheus               /bin/prometheus                             && \
    mv /prometheus/promtool                 /bin/promtool                               && \
    mv /prometheus/prometheus.yml           /etc/prometheus/prometheus.yml              && \
    mv /prometheus/LICENSE                  /LICENSE                                    && \
    mv /prometheus/NOTICE                   /NOTICE                                     && \
    rm -rf /prometheus/

WORKDIR /prometheus
RUN groupadd -r prometheus && useradd -r -g prometheus prometheus && \
    ln -s /usr/share/prometheus/console_libraries /usr/share/prometheus/consoles/ /etc/prometheus/ && \
    chown -R prometheus:prometheus /etc/prometheus /prometheus 

USER       prometheus
EXPOSE     9090
VOLUME     [ "/prometheus" ]
ENTRYPOINT [ "/bin/prometheus" ]
CMD        [ "--config.file=/etc/prometheus/prometheus.yml", \
             "--storage.tsdb.path=/prometheus", \
             "--web.console.libraries=/usr/share/prometheus/console_libraries", \
             "--web.console.templates=/usr/share/prometheus/consoles" ]
