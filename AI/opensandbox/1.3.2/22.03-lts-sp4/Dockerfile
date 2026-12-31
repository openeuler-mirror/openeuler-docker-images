ARG BASE=openeuler/openeuler:22.03-lts-sp4
FROM openeuler/python:3.11.13-oe2203lts AS python-runtime
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)
FROM ${BASE} AS builder
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=1.3.2

COPY --from=python-runtime /usr/local/python3.11.13 /usr/local/python3.11.13
ENV PATH=/usr/local/python3.11.13/bin:${PATH}

RUN dnf install -y \
      gcc gcc-c++ \
      libffi-devel \
      openssl-devel && \
    dnf clean all

WORKDIR /build

RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o opensandbox.tar.gz \
      https://github.com/opensandbox-group/OpenSandbox/archive/refs/tags/release-${VERSION}.tar.gz && \
    tar -xzf opensandbox.tar.gz --strip-components=1 && \
    rm -f opensandbox.tar.gz

RUN SETUPTOOLS_SCM_PRETEND_VERSION=${VERSION} \
    pip3 install --no-cache-dir --root=/install --prefix=/usr/local/python3.11.13 \
      -i https://pypi.tuna.tsinghua.edu.cn/simple \
      --extra-index-url https://pypi.org/simple \
      --retries 5 --timeout 60 \
      ./server

FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=1.3.2

LABEL author="openEuler CloudNative SIG" description="OpenSandbox lifecycle server for AI agent sandboxes"

ENV SANDBOX_CONFIG_PATH=/etc/opensandbox/config.toml \
    PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PATH=/usr/local/python3.11.13/bin:${PATH}

WORKDIR /app

COPY --from=python-runtime /usr/local/python3.11.13 /usr/local/python3.11.13
COPY --from=builder /install/usr/local/python3.11.13 /usr/local/python3.11.13
COPY --from=builder /build/server/LICENSE /app/LICENSE
COPY config.toml /etc/opensandbox/config.toml

RUN mkdir -p /var/lib/opensandbox

EXPOSE 8080

HEALTHCHECK --interval=30s --timeout=10s --start-period=30s --retries=3 \
    CMD curl -fsS http://127.0.0.1:8080/health || exit 1

USER root

ENTRYPOINT ["opensandbox-server"]
CMD ["--config", "/etc/opensandbox/config.toml"]
