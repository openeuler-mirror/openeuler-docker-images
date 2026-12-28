ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)
ARG VERSION=4.3.5

RUN dnf install -y \
      gcc gcc-c++ cmake make ragel perl pkgconf \
      glib2-devel pcre2-devel sqlite-devel libicu-devel \
      openssl-devel zlib-devel libsodium-devel libarchive-devel \
      luajit-devel libunwind-devel binutils-devel && \
    dnf clean all && \
    rm -rf /var/cache/dnf

RUN curl -fSL --connect-timeout 30 --retry 3 \
      -o /tmp/rspamd-${VERSION}.tar.gz \
      "https://github.com/rspamd/rspamd/archive/refs/tags/${VERSION}.tar.gz" && \
    tar -xzf /tmp/rspamd-${VERSION}.tar.gz -C /tmp && \
    cmake -S /tmp/rspamd-${VERSION} -B /tmp/rspamd-build \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_INSTALL_PREFIX=/usr \
      -DCONFDIR=/etc/rspamd \
      -DLOCAL_CONFDIR=/etc/rspamd \
      -DSHAREDIR=/usr/share/rspamd \
      -DRUNDIR=/var/run/rspamd \
      -DDBDIR=/var/lib/rspamd \
      -DLOGDIR=/var/log/rspamd \
      -DNO_SHARED=ON && \
    cmake --build /tmp/rspamd-build -j"$(nproc)" && \
    cmake --install /tmp/rspamd-build && \
    rm -rf /tmp/rspamd-${VERSION}.tar.gz /tmp/rspamd-${VERSION} /tmp/rspamd-build

FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)
ARG VERSION=4.3.5

RUN dnf install -y \
      glib2 pcre2 sqlite libicu openssl-libs \
      zlib libsodium libarchive luajit libunwind \
      binutils libatomic shadow ca-certificates && \
    dnf clean all && \
    rm -rf /var/cache/dnf

COPY --from=builder \
      /usr/bin/rspamd \
      /usr/bin/rspamd-${VERSION} \
      /usr/bin/rspamc \
      /usr/bin/rspamc-${VERSION} \
      /usr/bin/rspamadm \
      /usr/bin/rspamadm-${VERSION} \
      /usr/bin/
COPY --from=builder /usr/lib/rspamd /usr/lib/rspamd
COPY --from=builder /usr/share/rspamd /usr/share/rspamd
COPY --from=builder /etc/rspamd /etc/rspamd

RUN groupadd -r _rspamd && \
    useradd -r -g _rspamd -d /var/lib/rspamd -s /usr/sbin/nologin _rspamd && \
    mkdir -p /var/lib/rspamd /var/log/rspamd /var/run/rspamd /etc/rspamd/local.d /etc/rspamd/override.d && \
    chown -R _rspamd:_rspamd /var/lib/rspamd /var/log/rspamd /var/run/rspamd

VOLUME ["/var/lib/rspamd"]

EXPOSE 11332 11333 11334

ENV RSPAMD_LOCAL_ADDR=* \
    RSPAMD_LOG_TYPE=console

USER _rspamd

HEALTHCHECK --interval=30s --timeout=5s --start-period=30s --retries=3 \
    CMD bash -c 'exec 3<>/dev/tcp/127.0.0.1/${RSPAMD_PORT_CONTROLLER:-11334}; printf "GET /ping HTTP/1.0\r\n\r\n" >&3; grep -q pong <&3'

CMD ["/usr/bin/rspamd", "-f"]
