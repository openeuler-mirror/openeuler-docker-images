ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=3.0.19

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
    && echo "4e8f62b55980e8fc922750878105be7720a8f3286faafa57a2bf8c3f5a68dc81  modsecurity-${VERSION}.tar.gz" | sha256sum -c - \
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
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=3.0.19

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
