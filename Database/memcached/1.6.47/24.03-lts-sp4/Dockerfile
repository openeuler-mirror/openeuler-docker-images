ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG TARGETARCH
ARG VERSION=1.6.47

RUN dnf -y install shadow-utils

RUN groupadd --system --gid 11211 memcache && \
    useradd --system --gid memcache --uid 11211 memcache && \
    mkdir -p /memcache/rules && \
    mkdir -p /memcache/rules-temp && \
    mkdir -p /etc/memcache && \
    chown -R memcache:memcache /etc/memcache /memcache

RUN yum -y install gcc make libevent-devel && \
    yum clean all

RUN curl -o /tmp/memcached.tar.gz https://www.memcached.org/files/memcached-${VERSION}.tar.gz && \
    tar -zxvf /tmp/memcached.tar.gz -C /tmp && \
    cd /tmp/memcached-${VERSION} && \
    ./configure && \
    make && make install && \
    rm -rf /tmp/memcached.tar.gz /tmp/memcached-${VERSION}


COPY entrypoint.sh /
RUN chmod +x /entrypoint.sh
ENTRYPOINT ["/entrypoint.sh"]

USER memcache
EXPOSE 11211

CMD ["memcached", "-u", "daemon"]
