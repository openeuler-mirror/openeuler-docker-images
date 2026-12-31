ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)


ARG VERSION="2.9.6"
ENV ALLUXIO_HOME=/opt/alluxio \
    ALLUXIO_CONF_DIR=/etc/alluxio \
    ALLUXIO_LOGS_DIR=/var/log/alluxio

COPY entrypoint.sh /opt/docker/bin/
COPY libexec/ /opt/docker/libexec/
COPY conf/ ${ALLUXIO_CONF_DIR}

WORKDIR ${ALLUXIO_HOME}
RUN yum install -y java-1.8.0-openjdk-devel hostname maven
RUN set -e; \
    curl -fsSL -o /tmp/alluxio-src.tar.gz https://github.com/Alluxio/alluxio/archive/refs/tags/v${VERSION}.tar.gz; \
    mkdir -p /tmp/alluxio-src /tmp/asm/client /tmp/asm/server; \
    tar -xzf /tmp/alluxio-src.tar.gz -C /tmp/alluxio-src --strip-components=1; \
    curl -fsSL -o /tmp/asm/pom.xml https://raw.githubusercontent.com/Alluxio/alluxio/v${VERSION}/assembly/pom.xml; \
    curl -fsSL -o /tmp/asm/client/pom.xml https://raw.githubusercontent.com/Alluxio/alluxio/v${VERSION}/assembly/client/pom.xml; \
    curl -fsSL -o /tmp/asm/server/pom.xml https://raw.githubusercontent.com/Alluxio/alluxio/v${VERSION}/assembly/server/pom.xml; \
    mvn -B -q -f /tmp/asm/pom.xml package -DskipTests -Dcheckstyle.skip -Dlicense.skip -Dmaven.javadoc.skip -Dmaven.gitcommitid.skip=true; \
    DIST=/tmp/alluxio-dist/alluxio-${VERSION}; \
    mkdir -p ${DIST}/bin ${DIST}/libexec ${DIST}/lib ${DIST}/conf ${DIST}/logs/user ${DIST}/assembly ${DIST}/client ${DIST}/integration/fuse ${DIST}/integration/kubernetes ${DIST}/underFSStorage; \
    cp /tmp/alluxio-src/bin/alluxio /tmp/alluxio-src/bin/alluxio-common.sh /tmp/alluxio-src/bin/alluxio-masters.sh /tmp/alluxio-src/bin/alluxio-monitor.sh /tmp/alluxio-src/bin/alluxio-mount.sh /tmp/alluxio-src/bin/alluxio-start.sh /tmp/alluxio-src/bin/alluxio-stop.sh /tmp/alluxio-src/bin/alluxio-workers.sh /tmp/alluxio-src/bin/launch-process ${DIST}/bin/; \
    cp /tmp/alluxio-src/libexec/alluxio-config.sh ${DIST}/libexec/; \
    sed -i 's#assembly/client/target/alluxio-assembly-client-${VERSION}-jar-with-dependencies.jar#assembly/alluxio-client-${VERSION}.jar#; s#assembly/server/target/alluxio-assembly-server-${VERSION}-jar-with-dependencies.jar#assembly/alluxio-server-${VERSION}.jar#' ${DIST}/libexec/alluxio-config.sh; \
    cp /tmp/asm/client/target/alluxio-assembly-client-${VERSION}-jar-with-dependencies.jar ${DIST}/assembly/alluxio-client-${VERSION}.jar; \
    cp /tmp/asm/server/target/alluxio-assembly-server-${VERSION}-jar-with-dependencies.jar ${DIST}/assembly/alluxio-server-${VERSION}.jar; \
    for m in integration-tools-hms integration-tools-validation underfs-abfs underfs-adl underfs-cos underfs-cephfs underfs-cephfs-hadoop underfs-gcs underfs-local underfs-obs underfs-oss underfs-s3a underfs-swift underfs-wasb underfs-web underfs-hdfs; do \
        curl -fsSL -o ${DIST}/lib/alluxio-${m}-${VERSION}.jar https://repo1.maven.org/maven2/org/alluxio/alluxio-${m}/${VERSION}/alluxio-${m}-${VERSION}.jar; \
    done; \
    cp /tmp/alluxio-src/conf/alluxio-env.sh.template /tmp/alluxio-src/conf/alluxio-site.properties.template /tmp/alluxio-src/conf/core-site.xml.template /tmp/alluxio-src/conf/log4j.properties /tmp/alluxio-src/conf/metrics.properties.template /tmp/alluxio-src/conf/masters /tmp/alluxio-src/conf/workers /tmp/alluxio-src/conf/rocks-block-bloom.ini.template /tmp/alluxio-src/conf/rocks-block.ini.template /tmp/alluxio-src/conf/rocks-inode-bloom.ini.template /tmp/alluxio-src/conf/rocks-inode.ini.template ${DIST}/conf/; \
    chmod +x ${DIST}/bin/*; \
    tar -czf /tmp/alluxio.tar.gz -C /tmp/alluxio-dist alluxio-${VERSION}; \
    rm -rf /tmp/alluxio-src.tar.gz /tmp/alluxio-src /tmp/asm /tmp/alluxio-dist /root/.m2
RUN tar -zxf /tmp/alluxio.tar.gz --strip-components=1 && \
    chown -R root:root ${ALLUXIO_HOME} && \
    mkdir -p ${ALLUXIO_CONF_DIR} && \
    mkdir -p ${ALLUXIO_LOGS_DIR} && \
    chmod 755 /opt/docker/bin/entrypoint.sh

ENV PATH=$PATH:${ALLUXIO_HOME}/bin

ENTRYPOINT ["/opt/docker/bin/entrypoint.sh"]
CMD ["bash"]
