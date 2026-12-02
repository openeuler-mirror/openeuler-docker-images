ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=0.7.0
ARG MAVEN_VERSION=3.9.16

RUN dnf install -y \
      git gcc gcc-c++ make cmake \
      java-1.8.0-openjdk-devel curl && \
    dnf clean all

RUN curl -fSL -o apache-maven.tar.gz https://repo.huaweicloud.com/apache/maven/maven-3/${MAVEN_VERSION}/binaries/apache-maven-${MAVEN_VERSION}-bin.tar.gz && \
    mkdir -p /usr/local/maven && \
    tar -zxf apache-maven.tar.gz -C /usr/local/maven --strip-components=1 && \
    rm -rf apache-maven.tar.gz
ENV PATH=$PATH:/usr/local/maven/bin

RUN git clone --depth 1 --branch v${VERSION} https://github.com/apache/celeborn.git /opt/celeborn-src

WORKDIR /opt/celeborn-src
RUN ./build/make-distribution.sh -DskipTests \
      -Pspark-3.5 && \
    tar -xzf apache-celeborn-${VERSION}-bin.tgz -C /opt/ && \
    ln -s /opt/apache-celeborn-${VERSION}-bin /opt/celeborn

FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=0.7.0

RUN dnf install -y \
      java-1.8.0-openjdk \
      shadow && \
    dnf clean all

RUN groupadd -r celeborn && useradd -r -g celeborn celeborn

COPY --from=builder /opt/apache-celeborn-${VERSION}-bin /opt/apache-celeborn-${VERSION}-bin
RUN ln -s /opt/apache-celeborn-${VERSION}-bin /opt/celeborn && \
    mkdir -p /opt/apache-celeborn-${VERSION}-bin/logs /opt/apache-celeborn-${VERSION}-bin/pids && \
    for i in $(seq 1 16); do mkdir -p /mnt/disk$i; done && \
    chown -R celeborn:celeborn /opt/apache-celeborn-${VERSION}-bin /mnt/disk*

ENV CELEBORN_HOME=/opt/celeborn
ENV PATH=$PATH:/opt/celeborn/sbin

EXPOSE 9097 9098 9096

COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

USER celeborn

ENTRYPOINT ["/entrypoint.sh"]
WORKDIR /opt/celeborn
