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
RUN yum install -y java-1.8.0-openjdk-devel hostname
RUN curl -fSL -o /tmp/alluxio.tar.gz https://downloads.alluxio.io/downloads/files/${VERSION}/alluxio-${VERSION}-bin.tar.gz
RUN tar -zxf /tmp/alluxio.tar.gz --strip-components=1 && \
    chown -R root:root ${ALLUXIO_HOME} && \
    mkdir -p ${ALLUXIO_CONF_DIR} && \
    mkdir -p ${ALLUXIO_LOGS_DIR} && \
    chmod 755 /opt/docker/bin/entrypoint.sh

ENV PATH=$PATH:${ALLUXIO_HOME}/bin

ENTRYPOINT ["/opt/docker/bin/entrypoint.sh"]
CMD ["bash"]
