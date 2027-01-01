ARG BASE=openeuler/openeuler:24.03-lts-sp5
FROM ${BASE} as builder
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)
ARG VERSION=0.9.0

ENV SCALA_VERSION=2.12 \
    SPARK_HOME=/usr/lib/spark \
    SPARK_VERSION=3.4.2 \
    LIVY_HOME=/opt/livy \
    HADOOP_CONF_DIR=/etc/hadoop/conf

RUN dnf install -y wget unzip && \
    dnf clean all

RUN wget --timeout=60 --tries=3 https://dlcdn.apache.org/incubator/livy/${VERSION}-incubating/apache-livy-${VERSION}-incubating_${SCALA_VERSION}-bin.zip \
    && echo "50151be834bba3011fccbb564c3c9d6bf7a08af468c2082604f3c5b40ba95705a4c2e925e835bd58a58abcbeb18f3ab7bf588e01fa4f778ff9e82a4b91b9d2de  apache-livy-${VERSION}-incubating_${SCALA_VERSION}-bin.zip" | sha512sum -c - \
    && unzip apache-livy-${VERSION}-incubating_${SCALA_VERSION}-bin.zip \
    && mv apache-livy-${VERSION}-incubating_${SCALA_VERSION}-bin ${LIVY_HOME} \
    && rm -f apache-livy-${VERSION}-incubating_${SCALA_VERSION}-bin.zip

RUN wget --timeout=60 --tries=3 https://mirrors.huaweicloud.com/apache/spark/spark-${SPARK_VERSION}/spark-${SPARK_VERSION}-bin-hadoop3.tgz \
    && echo "c9470a557c96fe899dd1c9ea8d0dda3310eaf0155b2bb972f70a6d97fee8cdaf838b425c30df3d5856b2c31fc2be933537c111db72d0427eabb76c6abd92c1f1  spark-${SPARK_VERSION}-bin-hadoop3.tgz" | sha512sum -c - \
    && tar -xzf spark-${SPARK_VERSION}-bin-hadoop3.tgz \
    && mv spark-${SPARK_VERSION}-bin-hadoop3 ${SPARK_HOME} \
    && rm -f spark-${SPARK_VERSION}-bin-hadoop3.tgz


FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ENV LIVY_HOME=/opt/livy \
    SPARK_HOME=/usr/lib/spark \
    HADOOP_CONF_DIR=/etc/hadoop/conf

COPY --from=builder ${LIVY_HOME} ${LIVY_HOME}
COPY --from=builder ${SPARK_HOME} ${SPARK_HOME}

COPY entrypoint.sh /opt/entrypoint.sh
COPY log4j.properties ${LIVY_HOME}/conf/log4j.properties

RUN dnf install -y java-1.8.0-openjdk \
    && sed -i 's#livy--server\.out#livy-*-server.out#' /opt/entrypoint.sh \
    && mkdir -p /etc/hadoop/conf \
    && chmod +x /opt/entrypoint.sh \
    && dnf clean all \
    && rm -rf /var/cache/dnf

EXPOSE 8998

WORKDIR ${LIVY_HOME}

HEALTHCHECK --interval=30s --timeout=10s --start-period=40s --retries=3 CMD curl -fsS http://127.0.0.1:8998/sessions/ || exit 1

ENTRYPOINT ["/opt/entrypoint.sh"]
