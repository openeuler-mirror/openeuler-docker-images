ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=2.18.0
ARG MAVEN_VERSION=3.9.9
ARG SOURCE_SHA256=35e88d1a9f25add3bcd9ea2c5fcb1da61a72a6903c226f4b74724867fe51c469

RUN dnf install -y \
      java-11-openjdk-devel \
    && dnf clean all \
    && rm -rf /var/cache/dnf

RUN curl -fSL --connect-timeout 30 --retry 5 --retry-delay 5 \
      -o /tmp/apache-maven.tar.gz \
      https://repo.huaweicloud.com/apache/maven/maven-3/${MAVEN_VERSION}/binaries/apache-maven-${MAVEN_VERSION}-bin.tar.gz && \
    mkdir -p /usr/local/maven && \
    tar -zxf /tmp/apache-maven.tar.gz -C /usr/local/maven --strip-components=1 && \
    rm -f /tmp/apache-maven.tar.gz

ENV PATH=$PATH:/usr/local/maven/bin

WORKDIR /opt/imagej2

RUN curl -fSL --connect-timeout 30 --retry 5 --retry-delay 5 \
      -o imagej2-${VERSION}.tar.gz \
      https://github.com/imagej/imagej2/archive/refs/tags/imagej-${VERSION}.tar.gz && \
    echo "${SOURCE_SHA256}  imagej2-${VERSION}.tar.gz" | sha256sum -c - && \
    tar -zxf imagej2-${VERSION}.tar.gz && \
    rm -f imagej2-${VERSION}.tar.gz && \
    cd imagej2-imagej-${VERSION} && \
    mvn -B -Dscijava-plugins-platforms.version=0.3.1 -Pdeps -DskipTests package && \
    cp target/imagej-${VERSION}-all.jar /opt/imagej2/imagej-all.jar

FROM ${BASE}

ARG VERSION=2.18.0

RUN dnf install -y \
      java-11-openjdk-headless \
    && dnf clean all \
    && rm -rf /var/cache/dnf

COPY --from=builder /opt/imagej2/imagej-all.jar /opt/imagej2/imagej-all.jar

ENV LANG=C.UTF-8

WORKDIR /data

USER root

ENTRYPOINT ["java", "-jar", "/opt/imagej2/imagej-all.jar"]
