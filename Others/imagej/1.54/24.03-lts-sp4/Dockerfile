ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=1.54
ARG SOURCE_SHA256=f13e6d39ae0ac1e2635347e47d597df43716f68608221b819226559b8efa2450

RUN curl -fSL --connect-timeout 30 --retry 5 --retry-delay 5 \
      -o /tmp/ij154.zip \
      https://wsr.imagej.net/distros/cross-platform/ij154.zip && \
    echo "${SOURCE_SHA256}  /tmp/ij154.zip" | sha256sum -c - && \
    python3 -m zipfile -e /tmp/ij154.zip /opt && \
    rm -f /tmp/ij154.zip

FROM ${BASE}

ARG VERSION=1.54

RUN dnf install -y \
      java-11-openjdk-headless \
    && dnf clean all \
    && rm -rf /var/cache/dnf

COPY --from=builder /opt/ImageJ /opt/imagej

ENV LANG=C.UTF-8

WORKDIR /data

USER root

ENTRYPOINT ["java", "-jar", "/opt/imagej/ij.jar"]
