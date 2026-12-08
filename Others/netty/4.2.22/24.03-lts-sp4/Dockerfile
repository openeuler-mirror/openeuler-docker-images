ARG BASE=openeuler/openeuler:24.03-lts-sp4

FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)
ARG VERSION=4.2.22

RUN dnf install -y wget java-17-openjdk java-17-openjdk-devel gettext \
    && dnf clean all \
    && rm -rf /var/cache/dnf/*

ARG MAVEN_VERSION=3.9.14
RUN wget https://repo.huaweicloud.com/apache/maven/maven-3/${MAVEN_VERSION}/binaries/apache-maven-${MAVEN_VERSION}-bin.tar.gz \
    && mkdir -p /usr/local/maven \
    && tar -zxvf apache-maven-${MAVEN_VERSION}-bin.tar.gz -C /usr/local/maven --strip-components=1

ENV PATH=/usr/local/maven/bin:$PATH

WORKDIR /opt/netty

COPY NettyDemo.java src/main/java/demo/NettyDemo.java
COPY pom.xml.template pom.xml.template

ENV NETTY_VERSION=${VERSION}.Final

RUN envsubst < pom.xml.template > pom.xml \
    && mvn clean package -Dfile.encoding=UTF-8

CMD ["java", "-cp", "target/netty-demo-1.0-SNAPSHOT.jar", "demo.NettyDemo"]
