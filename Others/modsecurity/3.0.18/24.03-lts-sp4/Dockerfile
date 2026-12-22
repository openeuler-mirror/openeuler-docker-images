ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=3.0.18

RUN dnf install -y \
      gcc gcc-c++ make \
      pkgconf \
      yajl-devel pcre2-devel libxml2-devel libcurl-devel \
      lmdb-devel lua-devel libmaxminddb-devel \
      curl ca-certificates \
    && dnf clean all \
    && rm -rf /var/cache/dnf

WORKDIR /opt

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o modsecurity-${VERSION}.tar.gz \
      https://github.com/owasp-modsecurity/ModSecurity/releases/download/v${VERSION}/modsecurity-v${VERSION}.tar.gz \
    && echo "971e764a456c5b8da431026cfc7bd879d972e25d446e199920722433bdf3f920  modsecurity-${VERSION}.tar.gz" | sha256sum -c - \
    && tar -zxf modsecurity-${VERSION}.tar.gz \
    && rm modsecurity-${VERSION}.tar.gz

WORKDIR /opt/modsecurity-v${VERSION}

RUN ./configure --prefix=/usr/local/modsecurity \
    && make -j$(nproc) \
    && make install DESTDIR=/opt/modsecurity \
    && mkdir -p /opt/modsecurity/usr/local/share/licenses/modsecurity \
    && cp LICENSE /opt/modsecurity/usr/local/share/licenses/modsecurity/LICENSE \
    && mkdir -p /opt/modsecurity/etc/modsecurity \
    && cp modsecurity.conf-recommended /opt/modsecurity/etc/modsecurity/modsecurity.conf-recommended \
    && cp unicode.mapping /opt/modsecurity/etc/modsecurity/unicode.mapping

FROM ${BASE}

ARG VERSION=3.0.18

RUN dnf install -y \
      gcc gcc-c++ make pkgconf \
      yajl pcre2 libxml2 libcurl \
      lmdb lua libmaxminddb \
    && dnf clean all \
    && rm -rf /var/cache/dnf

COPY --from=builder /opt/modsecurity/ /

RUN printf '/usr/local/modsecurity/lib\n' > /etc/ld.so.conf.d/modsecurity.conf \
    && ldconfig

ENV PKG_CONFIG_PATH=/usr/local/modsecurity/lib/pkgconfig
ENV LD_LIBRARY_PATH=/usr/local/modsecurity/lib
ENV VERSION=${VERSION}

USER root

CMD ["bash"]
