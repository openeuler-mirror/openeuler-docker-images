ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)
ARG VERSION=8.2612.0

RUN dnf install -y wget gcc make libtool autoconf automake bison flex \
    python3-docutils zlib-devel json-c-devel libuuid-devel  \
    libgcrypt-devel libfastjson-devel libestr-devel  \
    libcurl-devel mysql-devel protobuf-c-compiler protobuf-c-devel snappy-devel \
    libyaml-devel diffutils \
    && dnf clean all \
    && rm -rf /var/cache/dnf

RUN wget https://www.rsyslog.com/files/download/rsyslog/rsyslog-${VERSION}.tar.gz \
    && tar -zxvf rsyslog-${VERSION}.tar.gz \
    && rm -f rsyslog-${VERSION}.tar.gz \
    && cd  rsyslog-${VERSION} \
    && ./configure --enable-mysql \
    && make -j $(nproc) \
    && make install

CMD ["bash"]
