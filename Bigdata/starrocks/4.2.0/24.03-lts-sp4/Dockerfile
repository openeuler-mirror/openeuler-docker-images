ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG TARGETARCH
ARG VERSION=4.2.0

RUN dnf install -y wget java-17-openjdk util-linux && dnf clean all
ENV JAVA_HOME=/usr/lib/jvm/jre-17-openjdk

WORKDIR /opt/starrocks

RUN wget -O starrocks.tar.gz https://releases.starrocks.io/starrocks/StarRocks-${VERSION}-ubuntu-${TARGETARCH}.tar.gz && \
    tar -xzf starrocks.tar.gz --strip-components=1 && \
    rm -f starrocks.tar.gz

EXPOSE 8030 8040 9030

COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

ENTRYPOINT ["/entrypoint.sh"]
CMD ["--daemon"]
