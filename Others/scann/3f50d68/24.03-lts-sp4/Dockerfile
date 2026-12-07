ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=1.4.2
ARG COMMIT=3f50d68

RUN dnf install -y \
      python3 python3-devel python3-pip && \
    dnf clean all

LABEL org.opencontainers.image.source="https://github.com/google-research/google-research" \
      org.opencontainers.image.revision="${COMMIT}"

# aarch64: the upstream scann 1.4.2 cp311 wheel is mislabeled and its extension
# module was compiled for Python 3.9, so use a Python 3.9 runtime with the cp39
# wheel; x86_64 keeps using the cp311 wheel with the distro python3.
RUN set -eux; \
    if [ "$(uname -m)" = "aarch64" ]; then \
      dnf install -y \
        gcc gcc-c++ make zlib-devel openssl-devel libffi-devel bzip2-devel \
        readline-devel sqlite-devel xz-devel findutils tar curl && \
      dnf clean all && \
      cd /tmp && \
      curl -fsSLO https://www.python.org/ftp/python/3.9.21/Python-3.9.21.tgz && \
      tar xzf Python-3.9.21.tgz && \
      cd Python-3.9.21 && \
      ./configure --prefix=/opt/python39 --with-ensurepip=install && \
      make -j"$(nproc)" && \
      make install && \
      cd /tmp && \
      rm -rf Python-3.9.21 Python-3.9.21.tgz && \
      /opt/python39/bin/python3 -m pip install --no-cache-dir -i https://pypi.org/simple scann==${VERSION}; \
    else \
      python3 -m pip install --no-cache-dir -i https://pypi.org/simple scann==${VERSION}; \
    fi
