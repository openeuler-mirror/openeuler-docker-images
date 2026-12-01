ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)
ARG VERSION=2.13.0

RUN dnf install -y shadow-utils findutils

RUN groupadd --system netdata && useradd --system -g netdata -s /sbin/nologin -M netdata

RUN arch="$(uname -m)"; \
    if [ "${arch}" = "x86_64" ]; then nd_arch=x86_64; else nd_arch=aarch64; fi; \
    curl -fSL --retry 3 -o /tmp/netdata.run \
        "https://github.com/netdata/netdata/releases/download/v2.13.0/netdata-${nd_arch}-v2.13.0.gz.run" && \
    chmod +x /tmp/netdata.run && \
    yes | /tmp/netdata.run -- --install-prefix=/opt/netdata --dont-start-it --dont-wait --non-interactive --no-updates --disable-telemetry && \
    rm -f /tmp/netdata.run

WORKDIR /opt

# installed by the pinned static build above



CMD ["./netdata/bin/netdata", "--help"]
