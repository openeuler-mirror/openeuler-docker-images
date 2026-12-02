ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=2.1.1
ARG SECRET=MASTER-SECRET-2.1.1

RUN dnf install -y git maven wget unzip shadow-utils java-1.8.0-openjdk-devel && \
    dnf clean all && rm -rf /var/cache/dnf

ENV JAVA_HOME=/usr/lib/jvm/java-1.8.0-openjdk
ENV PATH=${JAVA_HOME}/bin:${PATH}

ARG HADOOP_VERSION=3.4.1
RUN curl -fSL -o hadoop.tar.gz https://dlcdn.apache.org/hadoop/common/hadoop-${HADOOP_VERSION}/hadoop-${HADOOP_VERSION}.tar.gz; \
    mkdir -p /usr/local/hadoop && \
    tar -zxf hadoop.tar.gz -C /usr/local/hadoop --strip-components=1 && \
    rm -rf hadoop.tar.gz

ENV PATH=$PATH:/usr/local/hadoop/bin
ENV HADOOP_HOME=/usr/local/hadoop/

WORKDIR /opt
RUN wget https://dlcdn.apache.org/knox/${VERSION}/knox-${VERSION}.zip && \
    unzip knox-${VERSION}.zip && \
    rm -f knox-${VERSION}.zip

WORKDIR /opt/knox-${VERSION}

RUN ./bin/ldap.sh start && \
    ./bin/knoxcli.sh create-master --force --master "${SECRET}" && \
    ./bin/knoxcli.sh create-cert --hostname localhost

RUN useradd -m -s /bin/bash knoxuser && \
    chown -R knoxuser:knoxuser /opt/knox-${VERSION}

USER knoxuser
WORKDIR /opt/knox-${VERSION}

CMD ["./bin/gateway.sh", "start"]
