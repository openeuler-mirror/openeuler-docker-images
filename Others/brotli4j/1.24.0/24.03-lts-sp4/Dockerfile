ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=1.24.0
ARG MAVEN_VERSION=3.9.14
ARG SOURCE_SHA256=afcca0cfc0e61e8ba34d51f579667044bb1328f6673ebbca35dc6c157579f1e0

RUN dnf install -y \
      java-17-openjdk java-17-openjdk-devel \
      gcc gcc-c++ make cmake \
      curl tar \
    && dnf clean all \
    && rm -rf /var/cache/dnf

ENV JAVA_HOME=/usr/lib/jvm/java-17-openjdk
ENV PATH=${JAVA_HOME}/bin:${PATH}

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o /tmp/apache-maven-${MAVEN_VERSION}-bin.tar.gz \
      https://repo.huaweicloud.com/apache/maven/maven-3/${MAVEN_VERSION}/binaries/apache-maven-${MAVEN_VERSION}-bin.tar.gz \
    && mkdir -p /usr/local/maven \
    && tar -zxf /tmp/apache-maven-${MAVEN_VERSION}-bin.tar.gz -C /usr/local/maven --strip-components=1 \
    && rm -f /tmp/apache-maven-${MAVEN_VERSION}-bin.tar.gz

ENV PATH=/usr/local/maven/bin:${PATH}

WORKDIR /opt

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o brotli4j-${VERSION}.tar.gz \
      https://github.com/hyperxpro/Brotli4j/archive/refs/tags/v${VERSION}.tar.gz \
    && echo "${SOURCE_SHA256}  brotli4j-${VERSION}.tar.gz" | sha256sum -c - \
    && mkdir -p brotli4j-src \
    && tar -zxf brotli4j-${VERSION}.tar.gz -C brotli4j-src --strip-components=1 \
    && rm -f brotli4j-${VERSION}.tar.gz

WORKDIR /opt/brotli4j-src

RUN mvn -B -ntp clean package -Dmaven.javadoc.skip=true -Dmaven.source.skip=true

COPY Brotli4jDemo.java /opt/demo/Brotli4jDemo.java

RUN case "$(uname -m)" in \
      x86_64) NATIVE_ARCH=x86_64 ;; \
      aarch64) NATIVE_ARCH=aarch64 ;; \
      *) echo "Unsupported architecture: $(uname -m)" >&2; exit 1 ;; \
    esac \
    && mkdir -p /opt/brotli4j/lib /opt/demo/classes \
    && cp brotli4j/target/brotli4j-${VERSION}.jar \
          service/target/service-${VERSION}.jar \
          natives/linux-${NATIVE_ARCH}/target/native-linux-${NATIVE_ARCH}-${VERSION}.jar \
          /opt/brotli4j/lib/ \
    && javac -cp "/opt/brotli4j/lib/brotli4j-${VERSION}.jar:/opt/brotli4j/lib/service-${VERSION}.jar:/opt/brotli4j/lib/native-linux-${NATIVE_ARCH}-${VERSION}.jar" \
          -d /opt/demo/classes /opt/demo/Brotli4jDemo.java

FROM ${BASE}

ARG VERSION=1.24.0

RUN dnf install -y \
      java-17-openjdk java-17-openjdk-devel \
    && dnf clean all \
    && rm -rf /var/cache/dnf

COPY --from=builder /opt/brotli4j/lib /opt/brotli4j/lib
COPY --from=builder /opt/demo/classes /opt/brotli4j/demo
COPY --from=builder /opt/brotli4j-src/LICENSE /usr/local/share/licenses/brotli4j/LICENSE
COPY --from=builder /opt/brotli4j-src/NOTICE.txt /usr/local/share/licenses/brotli4j/NOTICE.txt
COPY --from=builder /opt/brotli4j-src/LICENSES /usr/local/share/licenses/brotli4j/LICENSES

ENV LANG=C.UTF-8
ENV BROTLI4J_HOME=/opt/brotli4j
ENV CLASSPATH=/opt/brotli4j/lib/*:/opt/brotli4j/demo

WORKDIR /workspace

USER root

CMD ["java", "-cp", "/opt/brotli4j/lib/*:/opt/brotli4j/demo", "demo.Brotli4jDemo"]
