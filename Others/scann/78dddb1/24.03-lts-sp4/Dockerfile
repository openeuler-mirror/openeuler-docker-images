ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=1.4.2
ARG COMMIT=78dddb1

RUN dnf install -y \
      python3 python3-devel python3-pip && \
    dnf clean all

LABEL org.opencontainers.image.source="https://github.com/google-research/google-research" \
      org.opencontainers.image.revision="${COMMIT}"

RUN python3 -m pip install --no-cache-dir -i https://pypi.org/simple scann==${VERSION}
