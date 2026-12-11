ARG BASE=openeuler/openeuler:24.03-lts-sp4

FROM ${BASE} as builder
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)
ARG TARGETARCH
ARG BUILDARCH

ENV JDK_VERSION=11.0.32.1_1
ENV JAVA_HOME=/usr/local/11.0.32.1_1
ENV KYUUBI_VERSION=1.13.0
ENV KYUUBI_HOME=/opt/kyuubi
ENV SPARK_VERSION=3.5.9

RUN dnf install -y wget procps && \
    dnf clean all

# Download Kyuubi
RUN wget https://dlcdn.apache.org/kyuubi/kyuubi-${KYUUBI_VERSION}/apache-kyuubi-${KYUUBI_VERSION}-bin.tgz && \
    tar -xzf apache-kyuubi-${KYUUBI_VERSION}-bin.tgz && \
    mv apache-kyuubi-${KYUUBI_VERSION}-bin ${KYUUBI_HOME} && \
    rm -f apache-kyuubi-${KYUUBI_VERSION}-bin.tgz

# Download Spark (as mentioned in quick start for Spark engine)
RUN wget https://repo.huaweicloud.com/apache/spark/spark-${SPARK_VERSION}/spark-${SPARK_VERSION}-bin-hadoop3.tgz && \
    tar -xzf spark-${SPARK_VERSION}-bin-hadoop3.tgz && \
    mv spark-${SPARK_VERSION}-bin-hadoop3 /opt/spark && \
    rm -f spark-${SPARK_VERSION}-bin-hadoop3.tgz

RUN if [ "$TARGETARCH" = "amd64" ]; then \
      JAVA_ARCH="x64"; \
    elif [ "$TARGETARCH" = "arm64" ]; then \
      JAVA_ARCH="aarch64"; \
    fi \
    && mkdir -p /usr/local/jre \
    && JDK_TAG=$(echo "${JDK_VERSION}" | sed 's/_/%2B/g') \
    && wget --tries=3 --timeout=30 -O jre.tar.gz "https://github.com/adoptium/temurin11-binaries/releases/download/jdk-${JDK_TAG}/OpenJDK11U-jre_${JAVA_ARCH}_linux_hotspot_${JDK_VERSION}.tar.gz" \
    && tar -zxvf jre.tar.gz --strip-components=1 -C /usr/local/jre \
    && rm -f jre.tar.gz


FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ENV KYUUBI_HOME=/opt/kyuubi
ENV SPARK_HOME=/opt/spark
ENV JAVA_HOME=/usr/local/jre
ENV PATH=${JAVA_HOME}/bin:$PATH

COPY --from=builder ${KYUUBI_HOME} ${KYUUBI_HOME}
COPY --from=builder ${SPARK_HOME} ${SPARK_HOME}
COPY --from=builder ${JAVA_HOME} ${JAVA_HOME}

RUN dnf install -y findutils && \
    dnf clean all

RUN echo "export JAVA_HOME=${JAVA_HOME}" >> ${KYUUBI_HOME}/conf/kyuubi-env.sh && \
    echo "export SPARK_HOME=${SPARK_HOME}" >> ${KYUUBI_HOME}/conf/kyuubi-env.sh

EXPOSE 10009

WORKDIR ${KYUUBI_HOME}

HEALTHCHECK --interval=30s --timeout=5s CMD /opt/kyuubi/bin/kyuubi status >/dev/null 2>&1 || exit 1

ENTRYPOINT ["/bin/bash", "-c", "bin/kyuubi start && exec tail -f /dev/null"]
