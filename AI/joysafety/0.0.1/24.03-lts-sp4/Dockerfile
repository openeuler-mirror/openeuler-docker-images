ARG VERSION=0.0.1
ARG MAVEN_VERSION=3.8.1

FROM openeuler/openeuler:24.03-lts-sp4 AS builder

ARG VERSION
ARG MAVEN_VERSION

RUN dnf install -y \
      git curl tar gzip \
      java-1.8.0-openjdk-devel && \
    dnf clean all

RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 -o /tmp/apache-maven.tar.gz https://repo.huaweicloud.com/apache/maven/maven-3/${MAVEN_VERSION}/binaries/apache-maven-${MAVEN_VERSION}-bin.tar.gz && \
    mkdir -p /usr/local/maven && \
    tar -zxf /tmp/apache-maven.tar.gz -C /usr/local/maven --strip-components=1 && \
    rm -f /tmp/apache-maven.tar.gz

ENV PATH=$PATH:/usr/local/maven/bin

RUN git init /build/src && \
    cd /build/src && \
    git remote add origin https://github.com/JoySafety/JoySafety.git && \
    git fetch --depth 1 --filter=blob:none origin tag ${VERSION} && \
    git sparse-checkout init --cone && \
    git sparse-checkout set safety/safety-api deploy example/safety-api && \
    git checkout FETCH_HEAD

WORKDIR /build/src/safety/safety-api

RUN mvn -B -s /build/src/deploy/settings.xml clean package -Dmaven.test.skip=true

FROM openeuler/openeuler:24.03-lts-sp4

ARG VERSION

RUN dnf install -y \
      java-1.8.0-openjdk \
      curl \
      shadow-utils && \
    groupadd -r joysafety && \
    useradd -r -g joysafety joysafety && \
    dnf clean all

WORKDIR /work

COPY --from=builder /build/src/safety/safety-api/target/LlmSecDefenseApi.jar /work/LlmSecDefenseApi.jar
COPY --from=builder /build/src/example/safety-api/conf/application_example.properties /work/conf/application.properties
COPY --from=builder /build/src/example/safety-api/conf/log4j2-example.xml /work/conf/log4j2.xml

RUN mkdir -p /work/logs && \
    chown -R joysafety:joysafety /work

ENV API_APP_CONF_FILE=/work/conf/application.properties
ENV API_LOG_CONF_FILE=/work/conf/log4j2.xml
ENV LOG_HOME_DIR=/work/logs
ENV JAVA_OPTS=""

USER joysafety

EXPOSE 8007

HEALTHCHECK --interval=30s --timeout=5s --start-period=60s --retries=3 \
    CMD curl -fsS http://127.0.0.1:8007/basic/healthcheck || exit 1

ENTRYPOINT ["sh", "-c", "exec java $JAVA_OPTS -jar /work/LlmSecDefenseApi.jar --spring.config.location=${API_APP_CONF_FILE} --logging.config=file:${API_LOG_CONF_FILE}"]
