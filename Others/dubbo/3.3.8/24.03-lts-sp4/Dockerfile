ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} as BUILDER
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)
ARG VERSION=3.3.8

RUN dnf install -y wget unzip gettext java-17-openjdk java-17-openjdk-devel maven git \
    && dnf clean all \
    && rm -rf /var/cache/dnf

ENV LANG="C.UTF-8"
ENV JAVA_HOME=/usr/lib/jvm/java-17-openjdk
ENV PATH="${JAVA_HOME}/bin:${PATH}"

ARG NACOS_VERSION=3.0.0
RUN cd /home \
    && wget https://github.com/alibaba/nacos/releases/download/${NACOS_VERSION}/nacos-server-${NACOS_VERSION}.zip \
    && unzip nacos-server-${NACOS_VERSION}.zip \
    && rm -f nacos-server-${NACOS_VERSION}.zip

COPY application.properties /home/nacos/conf/application.properties

RUN cd /home \
    && wget https://dubbo-demo.oss-cn-hangzhou.aliyuncs.com/quickstart/dubbo-quickstart.zip \
    && unzip dubbo-quickstart.zip \
    && rm -f dubbo-quickstart.zip \
    && rm -f pom.xml

RUN cd /home \
    && wget https://github.com/apache/dubbo/archive/refs/tags/${VERSION}.tar.gz \
    && tar -xzf ${VERSION}.tar.gz \
    && cd dubbo-${VERSION} \
    && mvn -B install \
        -pl dubbo-distribution/dubbo-bom,dubbo-dependencies-bom,dubbo-spring-boot-project/dubbo-spring-boot-starters/dubbo-spring-boot-starter,dubbo-spring-boot-project/dubbo-spring-boot-starters/dubbo-nacos-spring-boot-starter,dubbo-spring-boot-project/dubbo-spring-boot-starters/dubbo-zookeeper-curator5-spring-boot-starter \
        -am \
        -DskipTests -Dmaven.test.skip=true -Dcheckstyle.skip=true -Drat.skip=true -Dspotless.check.skip=true -Dmaven.javadoc.skip=true -Djacoco.skip=true \
    && cd /home \
    && rm -rf dubbo-${VERSION} ${VERSION}.tar.gz

WORKDIR /home/dubbo-quickstart

ENV DUBBO_VERSION=${VERSION}

COPY pom.xml.template pom.xml.template
COPY entrypoint.sh entrypoint.sh

RUN chmod +x entrypoint.sh

EXPOSE 50051

ENTRYPOINT ["./entrypoint.sh"]
