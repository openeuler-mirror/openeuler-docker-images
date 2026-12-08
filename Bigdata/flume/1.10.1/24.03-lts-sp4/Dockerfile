ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM $BASE
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=1.10.1

RUN yum install -y java-17-openjdk-devel curl tar gzip && \
    yum clean all

ENV JAVA_HOME=/usr/lib/jvm/java-17-openjdk

RUN curl -fSL -o /tmp/apache-flume-${VERSION}-bin.tar.gz https://archive.apache.org/dist/flume/${VERSION}/apache-flume-${VERSION}-bin.tar.gz && \
    curl -fSL -o /tmp/apache-flume-${VERSION}-bin.tar.gz.sha512 https://archive.apache.org/dist/flume/${VERSION}/apache-flume-${VERSION}-bin.tar.gz.sha512 && \
    cd /tmp && printf '%s  %s\n' "$(cut -d' ' -f1 apache-flume-${VERSION}-bin.tar.gz.sha512)" "apache-flume-${VERSION}-bin.tar.gz" | sha512sum -c - && \
    mkdir -p /usr/local/flume && \
    tar -zxf apache-flume-${VERSION}-bin.tar.gz -C /usr/local/flume --strip-components=1 && \
    rm -rf apache-flume-${VERSION}-bin.tar.gz apache-flume-${VERSION}-bin.tar.gz.sha512

ENV PATH=$PATH:/usr/local/flume/bin

ENTRYPOINT ["flume-ng", "version"]
