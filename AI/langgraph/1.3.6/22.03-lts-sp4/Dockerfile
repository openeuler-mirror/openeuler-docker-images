ARG BASE=openeuler/openeuler:22.03-lts-sp4
FROM ${BASE} AS builder
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG TARGETARCH
ARG VERSION=1.3.6

RUN case "${TARGETARCH}" in \
      amd64) PYARCH="x86_64" ;; \
      arm64) PYARCH="aarch64" ;; \
      *) echo "Unsupported TARGETARCH: ${TARGETARCH}" >&2; exit 1 ;; \
    esac && \
    curl -fsSL "https://github.com/astral-sh/python-build-standalone/releases/download/20261215/cpython-3.11.18+20261215-${PYARCH}-unknown-linux-gnu-install_only.tar.gz" \
      | tar -xz -C /opt && \
    /opt/python/bin/python3 --version && \
    /opt/python/bin/pip3 --version

ENV PATH=/opt/python/bin:${PATH}

RUN pip install --no-cache-dir -i https://pypi.org/simple langgraph==${VERSION}
