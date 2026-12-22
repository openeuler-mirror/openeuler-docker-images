ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM $BASE
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=3.0.1

RUN curl -fSL -o hbase.tar.gz https://dlcdn.apache.org/hbase/${VERSION}/hbase-${VERSION}-bin.tar.gz; \
    mkdir -p /usr/local/hbase && \
    tar -zxf hbase.tar.gz -C /usr/local/hbase --strip-components=1 && \
    rm -rf hbase.tar.gz

ENV PATH=$PATH:/usr/local/hbase/bin

RUN yum install -y java-17-openjdk-devel findutils && \
    yum clean all

ENV JAVA_HOME=/usr/lib/jvm/java-17-openjdk

EXPOSE 8080 8085 9090 9095 2181 16010
ENTRYPOINT ["hbase", "version"]
