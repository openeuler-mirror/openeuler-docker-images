ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM $BASE
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=10.6.0
ARG SHA512=caf097c45734ec1878ae1d51ef38a3269fde3e61aed0671fc924b2def685d50cfdc0224376b11db705a706392d0ef777a7f80cbba5c9bd231b3469ac9151abb0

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
