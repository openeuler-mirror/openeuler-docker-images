ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM $BASE
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=10.6.1
ARG SHA512=fa3c4e9ccd2e2547fe007a56a9ce266b77ca636c7308ed55e9db400c01e5cb717a7cbee134d39ef93d9d08585d2f97cf6ada18f75d87bb08dfd415c066134333

# setup java env
RUN yum install -y java-21-openjdk-devel util-linux xorg-x11-server-Xvfb && \
    yum clean all
ENV JAVA_HOME=/usr/lib/jvm/java-21-openjdk

# install lucene
RUN curl -fSL -o /tmp/lucene.tar.gz https://archive.apache.org/dist/lucene/java/${VERSION}/lucene-${VERSION}.tgz && \
    echo "${SHA512}  /tmp/lucene.tar.gz" | sha512sum -c - && \
    mkdir -p /usr/local/lucene && \
    tar -zxf /tmp/lucene.tar.gz -C /usr/local/lucene --strip-components=1 && \
    rm -rf /tmp/lucene.tar.gz

WORKDIR /usr/local/lucene/bin
