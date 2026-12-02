ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG TARGETARCH
ARG VERSION=8.0.5
ARG COMMIT=24a7d8bb1c8226548c0cae599667eb128359f5f3

RUN yum install -y java-21-openjdk-devel git && \
    yum clean all && \
    cd / && \
    curl -fSL -o apache-maven.tar.gz https://repo.huaweicloud.com/apache/maven/maven-3/3.9.16/binaries/apache-maven-3.9.16-bin.tar.gz && \
    echo "831a8591fe20c8243b1dbe7d71e3244f31d1665b0804b2e825e38cbbe5ce0cafb8338851f90780735568773e0a6cd07bbec107cda0b896b008b861075358b6f6  apache-maven.tar.gz" | sha512sum -c - && \
    mkdir -p /usr/local/maven && \
    tar -zxf apache-maven.tar.gz -C /usr/local/maven --strip-components=1 && \
    rm -rf apache-maven.tar.gz

ENV MAVEN_HOME=/usr/local/maven
ENV PATH=${MAVEN_HOME}/bin:$PATH

WORKDIR /
RUN git clone -b ${VERSION} https://github.com/eclipse-ee4j/glassfish.git && \
    cd glassfish && \
    git checkout ${COMMIT} && \
    mvn clean install -Pfastest -T4C && \
    find /glassfish -mindepth 1 -maxdepth 1 ! -name appserver -exec rm -rf {} + && \
    find /glassfish/appserver -mindepth 1 -maxdepth 1 ! -name distributions -exec rm -rf {} + && \
    find /glassfish/appserver/distributions -mindepth 1 -maxdepth 1 ! -name web -exec rm -rf {} + && \
    find /glassfish/appserver/distributions/web -mindepth 1 -maxdepth 1 ! -name target -exec rm -rf {} + && \
    find /glassfish/appserver/distributions/web/target -mindepth 1 -maxdepth 1 ! -name stage -exec rm -rf {} + && \
    find /glassfish/appserver/distributions/web/target/stage -mindepth 1 -maxdepth 1 ! -name glassfish8 -exec rm -rf {} + && \
    rm -rf /root/.m2
