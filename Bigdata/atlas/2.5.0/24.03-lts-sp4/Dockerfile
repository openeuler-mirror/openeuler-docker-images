ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM $BASE
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=2.5.0
ARG ATLAS_COMMIT=234608315f29b643c2dd7632cad0e8ef2a15c696

RUN yum install -y git maven java-1.8.0-openjdk-devel make gcc g++ hostname python3 curl && \
    yum clean all

ENV MAVEN_OPTS="-Xms512m -Xmx4g"
RUN git clone --depth 1 --branch release-${VERSION} https://github.com/apache/atlas.git && \
    cd /atlas && \
    test "$(git rev-parse HEAD)" = "${ATLAS_COMMIT}" && \
    mvn clean install -DskipTests -T 2C && \
    mvn clean \
        -Dhttps.protocols=TLSv1.2 \
        -DskipTests \
        -Drat.skip=true \
        package -Pdist,embedded-hbase-solr && \
    mkdir -p /atlas-server && \
    tar -xzvf /atlas/distro/target/apache-atlas-${VERSION}-server.tar.gz -C /atlas-server --strip-components=1 && \
    echo -e 'export JAVA_HOME=/usr/lib/jvm/java-1.8.0-openjdk' >> /atlas-server/conf/atlas-env.sh && \
    mkdir -p /atlas-server/hbase/conf/ && \
    cp /atlas/dev-support/atlas-docker/scripts/hbase-site.xml /atlas-server/hbase/conf/ && \
    rm -rf /atlas

COPY atlas_config.patch /atlas-server/
WORKDIR /atlas-server
RUN yum install -y patch && \
    patch -p1 < atlas_config.patch && \
    sed -i 's#/apache-atlas/logs/application.log#/atlas-server/logs/application.log#' bin/atlas_config.py

EXPOSE 21000
