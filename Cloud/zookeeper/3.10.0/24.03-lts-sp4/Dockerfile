ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG TARGETARCH
ARG VERSION=3.10.0

RUN yum -y install java-17-openjdk-headless curl tar gzip && \
    yum clean all

RUN cd /tmp && \
    curl -fsSL -o apache-zookeeper-${VERSION}-bin.tar.gz https://archive.apache.org/dist/zookeeper/zookeeper-${VERSION}/apache-zookeeper-${VERSION}-bin.tar.gz && \
    curl -fsSL -o apache-zookeeper-${VERSION}-bin.tar.gz.sha512 https://archive.apache.org/dist/zookeeper/zookeeper-${VERSION}/apache-zookeeper-${VERSION}-bin.tar.gz.sha512 && \
    sha512sum -c apache-zookeeper-${VERSION}-bin.tar.gz.sha512 && \
    tar -zxvf apache-zookeeper-${VERSION}-bin.tar.gz -C /tmp && \
    cd /tmp/apache-zookeeper-${VERSION}-bin/conf && \
    touch zoo.cfg && echo -e 'tickTime=2000\ndataDir=/var/lib/zookeeper/data\ndataLogDir=/var/lib/zookeeper/data-log\nclientPort=2181\nadmin.serverPort=8081' > zoo.cfg

WORKDIR /tmp/apache-zookeeper-${VERSION}-bin/

EXPOSE 2181 8081

CMD ["bin/zkServer.sh", "start-foreground"]
