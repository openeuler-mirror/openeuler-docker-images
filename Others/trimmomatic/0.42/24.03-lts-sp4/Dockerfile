ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=0.42

RUN dnf install -y unzip && \
    dnf clean all

WORKDIR /opt/trimmomatic

RUN curl -fSL --connect-timeout 30 --max-time 300 --retry 3 --retry-delay 5 \
      -o /tmp/Trimmomatic-${VERSION}.zip \
      https://github.com/usadellab/Trimmomatic/releases/download/v${VERSION}/Trimmomatic-${VERSION}.zip && \
    echo "b1f13b32f12bad2508ee0d6f9482cf4d2793187f629ca96d4a52e4c181c86eea  /tmp/Trimmomatic-${VERSION}.zip" | sha256sum -c - && \
    unzip -q /tmp/Trimmomatic-${VERSION}.zip -d /opt/trimmomatic && \
    mv /opt/trimmomatic/trimmomatic-${VERSION}.jar /opt/trimmomatic/trimmomatic.jar && \
    rm -f /tmp/Trimmomatic-${VERSION}.zip

FROM ${BASE}

ARG VERSION=0.42

RUN dnf install -y java-25-openjdk-headless && \
    dnf clean all

COPY --from=builder /opt/trimmomatic/trimmomatic.jar /opt/trimmomatic/trimmomatic.jar
COPY --from=builder /opt/trimmomatic/adapters /opt/trimmomatic/adapters
COPY --from=builder /opt/trimmomatic/LICENSE /opt/trimmomatic/LICENSE

ENV LANG=C.UTF-8
ENV VERSION=${VERSION}

WORKDIR /workspace
USER root

ENTRYPOINT ["java", "-jar", "/opt/trimmomatic/trimmomatic.jar"]
CMD ["-version"]
