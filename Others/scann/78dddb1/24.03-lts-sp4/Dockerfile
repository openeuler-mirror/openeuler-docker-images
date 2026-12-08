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

RUN if [ "$(uname -m)" != "aarch64" ]; then \
      python3 -m pip install --no-cache-dir -i https://pypi.org/simple scann==${VERSION}; \
    fi

RUN if [ "$(uname -m)" = "aarch64" ]; then \
      set -e; \
      dnf install -y gcc gcc-c++ make zlib-devel bzip2-devel libffi-devel \
        openssl-devel readline-devel sqlite-devel xz-devel ncurses-devel \
        gdbm-devel tar wget; \
      dnf clean all; \
      wget -q https://www.python.org/ftp/python/3.9.20/Python-3.9.20.tgz -O /tmp/Python-3.9.20.tgz; \
      tar xzf /tmp/Python-3.9.20.tgz -C /tmp; \
      cd /tmp/Python-3.9.20; \
      ./configure --prefix=/opt/python39 --with-ensurepip=install; \
      make -j"$(nproc)"; \
      make install; \
      /opt/python39/bin/python3 -m pip install --no-cache-dir -i https://pypi.org/simple scann==${VERSION}; \
      rm -rf /tmp/Python-3.9.20 /tmp/Python-3.9.20.tgz; \
    fi
