ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM $BASE
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=2.0.0

RUN yum install -y java-17-openjdk-devel curl tar gzip && \
    yum clean all

ENV JAVA_HOME=/usr/lib/jvm/java-17-openjdk

RUN curl -fSL -o flume.tar.gz https://github.com/apache/logging-flume/archive/refs/tags/rel/${VERSION}.tar.gz && \
    mkdir -p /usr/local/flume && \
    tar -zxf flume.tar.gz -C /usr/local/flume --strip-components=1 && \
    rm -rf flume.tar.gz

ENV PATH=$PATH:/usr/local/flume/bin

RUN cd /usr/local/flume && \
    mkdir -p lib bin && \
    ./mvnw -B -DskipTests -Dspotbugs.skip=true -Dpmd.skip=true -Drat.skip=true -Dspotless.check.skip=true package && \
    ./mvnw -B -q dependency:copy-dependencies -DincludeScope=runtime -DoutputDirectory=/usr/local/flume/lib -DexcludeGroupIds=org.apache.flume && \
    find . -path "*/target/*-${VERSION}.jar" ! -path "./flume-core-test/*" ! -path "./flume-tools/*" -exec cp {} /usr/local/flume/lib/ \; && \
    printf '%s\n' \
      '#!/bin/sh' \
      'FLUME_HOME=/usr/local/flume' \
      'case "$1" in' \
      '  version)' \
      '    echo "Flume '${VERSION}'"' \
      '    ;;' \
      '  agent)' \
      '    shift' \
      '    exec java ${JAVA_OPTS} -cp "${FLUME_HOME}/lib/*:${FLUME_HOME}/conf" org.apache.flume.node.Application "$@"' \
      '    ;;' \
      '  *)' \
      '    echo "Usage: flume-ng {agent|version} ..." >&2' \
      '    exit 1' \
      '    ;;' \
      'esac' > /usr/local/flume/bin/flume-ng && \
    chmod +x /usr/local/flume/bin/flume-ng && \
    rm -rf /root/.m2 && \
    find /usr/local/flume -mindepth 1 -maxdepth 1 ! -name lib ! -name bin ! -name conf ! -name LICENSE.txt ! -name NOTICE.txt ! -name RELEASE-NOTES -exec rm -rf {} +

ENTRYPOINT ["flume-ng", "version"]
