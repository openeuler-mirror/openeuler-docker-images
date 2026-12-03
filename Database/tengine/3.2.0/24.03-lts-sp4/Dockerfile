ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=3.2.0
ENV TENGINE_URL=https://github.com/alibaba/tengine/archive/refs/tags/${VERSION}.tar.gz

RUN yum install -y gcc make zlib-devel pcre-devel openssl-devel jemalloc-devel chkconfig && \
    yum clean all

WORKDIR /tengine

RUN curl -fSL -o tengine.tar.gz ${TENGINE_URL} && \
    tar -xzf tengine.tar.gz --strip-components=1 && \
    rm tengine.tar.gz

RUN ./configure --prefix=/usr/local/nginx --sbin-path=/usr/local/nginx/sbin/nginx --with-jemalloc && \
    make -j$(nproc) && \
    make install && \
    rm -rf /tengine
