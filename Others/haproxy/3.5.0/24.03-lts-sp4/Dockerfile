ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)
ARG VERSION=3.5.0

RUN dnf install -y wget gcc make openssl-devel pcre2-devel lua-devel zlib-devel systemd-devel \
    && dnf clean all

WORKDIR /opt

RUN wget https://www.haproxy.org/download/${VERSION%.*}/src/haproxy-${VERSION}.tar.gz \
    && tar -zxvf haproxy-${VERSION}.tar.gz \
    && rm -f haproxy-${VERSION}.tar.gz

WORKDIR /opt/haproxy-${VERSION}

RUN make clean \
    && make -j $(nproc) TARGET=linux-glibc USE_OPENSSL=1 USE_QUIC=1 USE_QUIC_OPENSSL_COMPAT=1 USE_LUA=1 USE_PCRE2=1 \
    && make install

CMD ["haproxy", "--help"]
