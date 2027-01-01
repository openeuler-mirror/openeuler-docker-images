ARG BASE=openeuler/openeuler:24.03-lts-sp5

FROM ${BASE} AS builder
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)
ARG VERSION=39.0.0
ARG SHA512=5daf253da1fa1a5a1d6ccb43d352a02dce33d2bf1e014f9f738b65e3419a9c4b292c26c6983c107a51cd6e1c386d0f80e363b244ab2b3515d237fc9b25e64269
ARG DRUID_HOME=/opt/druid

RUN dnf install -y wget && dnf clean all

RUN wget --timeout=60 --tries=3 -O apache-druid-${VERSION}-bin.tar.gz https://repo.huaweicloud.com/apache/druid/${VERSION}/apache-druid-${VERSION}-bin.tar.gz \
    && echo "${SHA512}  apache-druid-${VERSION}-bin.tar.gz" | sha512sum -c - \
    && tar -zxf apache-druid-${VERSION}-bin.tar.gz \
    && mv apache-druid-${VERSION} ${DRUID_HOME} \
    && rm -f apache-druid-${VERSION}-bin.tar.gz


FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)
ARG DRUID_HOME=/opt/druid

RUN dnf install -y java-25-openjdk-headless busybox iproute shadow-utils perl && \
    dnf clean all

RUN groupadd -r druid && \
    useradd -r -g druid -d ${DRUID_HOME} -s /bin/bash druid

RUN mkdir -p ${DRUID_HOME}/log && \
    chown -R druid:druid ${DRUID_HOME} && \
    chmod 775 ${DRUID_HOME}/log

COPY --from=builder --chown=druid:druid ${DRUID_HOME} ${DRUID_HOME}

USER druid
WORKDIR ${DRUID_HOME}

EXPOSE 8888

HEALTHCHECK --interval=30s --timeout=10s --start-period=120s --retries=5 CMD python3 -c "import urllib.request; urllib.request.urlopen('http://127.0.0.1:8888/status/ready', timeout=5)"

ENTRYPOINT ["./bin/start-druid", "--services", "broker,router,coordinator-overlord,historical,zookeeper"]
