ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG TARGETARCH
ARG VERSION=5.0.10-tentative

RUN yum -y install java-11-openjdk-devel ant ant-junit git make python3-pip procps-ng curl util-linux && \
    yum clean all

ENV JAVA_HOME=/usr/lib/jvm/java-11-openjdk

RUN git clone --depth 1 --branch ${VERSION} https://github.com/apache/cassandra.git /tmp/cassandra-src && \
    cd /tmp/cassandra-src && \
    ant artifacts -Drelease=true -Dant.gen-doc.skip=true -Djavadoc.skip=true -Dcheck.skip=true

FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=5.0.10-tentative

RUN yum -y install java-11-openjdk-headless util-linux && \
    yum clean all

RUN groupadd --system --gid 1000 cassandra && \
    useradd --system --gid cassandra --uid 1000 cassandra

COPY --from=builder /tmp/cassandra-src/build/apache-cassandra-5.0.10-bin.tar.gz /tmp/cassandra-${VERSION}.tar.gz

RUN tar -zxvf /tmp/cassandra-${VERSION}.tar.gz -C /tmp && \
    mv /tmp/apache-cassandra-5.0.10 /tmp/apache-cassandra-${VERSION} && \
    rm -rf /tmp/cassandra-${VERSION}.tar.gz

EXPOSE 7000 7001 7199 9042 9160

WORKDIR /tmp/apache-cassandra-${VERSION}/bin

CMD ["./cassandra", "-f", "-R"]
