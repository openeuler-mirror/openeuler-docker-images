ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=3.5.0

RUN dnf install -y \
      curl ca-certificates && \
    dnf clean all

RUN curl -fSL --connect-timeout 30 --retry 3 -o /tmp/picard.jar \
      https://github.com/broadinstitute/picard/releases/download/${VERSION}/picard.jar && \
    mkdir -p /opt/picard && \
    cp /tmp/picard.jar /opt/picard/picard.jar && \
    rm -f /tmp/picard.jar

FROM ${BASE}

ARG VERSION=3.5.0

RUN dnf install -y \
      java-17-openjdk-headless \
      R \
      ca-certificates && \
    dnf clean all

COPY --from=builder /opt/picard /opt/picard

ENV JAVA_HOME=/usr/lib/jvm/jre-17-openjdk
ENV PATH=${JAVA_HOME}/bin:${PATH}
ENV PICARD=/opt/picard/picard.jar

WORKDIR /data

USER root
CMD ["/bin/bash"]
