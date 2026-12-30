ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=1.24

RUN dnf install -y \
      curl ca-certificates && \
    dnf clean all

RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o /tmp/pilon-${VERSION}.jar \
      https://github.com/broadinstitute/pilon/releases/download/v${VERSION}/pilon-${VERSION}.jar && \
    mkdir -p /opt/pilon && \
    mv /tmp/pilon-${VERSION}.jar /opt/pilon/pilon.jar

FROM ${BASE}

ARG VERSION=1.24

RUN dnf install -y \
      java-17-openjdk-headless && \
    dnf clean all

COPY --from=builder /opt/pilon /opt/pilon

RUN printf '%s\n' '#!/bin/sh' 'exec java -jar /opt/pilon/pilon.jar "$@"' > /usr/local/bin/pilon && \
    chmod 0755 /usr/local/bin/pilon

ENV PILON_JAR=/opt/pilon/pilon.jar

WORKDIR /data

USER root

CMD ["/bin/bash"]
