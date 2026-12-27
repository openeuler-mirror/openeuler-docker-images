ARG BASE=openeuler/openeuler:22.03-lts-sp4
FROM ${BASE} AS builder
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=4.16.0
ARG TAG=v${VERSION}
ARG PYTHON_VERSION=3.11.9

RUN dnf install -y \
      git make curl tar gzip xz \
      gcc gcc-c++ \
      bzip2-devel libffi-devel openssl-devel zlib-devel xz-devel \
      ncurses-devel readline-devel sqlite-devel && \
    dnf clean all && rm -rf /var/cache/dnf

ENV QEMU_CPU=max

RUN curl -fsSL -o /tmp/Python-${PYTHON_VERSION}.tgz \
      https://www.python.org/ftp/python/${PYTHON_VERSION}/Python-${PYTHON_VERSION}.tgz && \
    tar -xzf /tmp/Python-${PYTHON_VERSION}.tgz -C /tmp && \
    cd /tmp/Python-${PYTHON_VERSION} && \
    ./configure --prefix=/opt/python --with-ensurepip=install && \
    make -j4 && \
    make altinstall && \
    ln -sf /opt/python/bin/python3.11 /opt/python/bin/python3 && \
    ln -sf /opt/python/bin/python3.11 /opt/python/bin/python && \
    rm -rf /tmp/Python-${PYTHON_VERSION}*

RUN /opt/python/bin/python3 -m venv /opt/venv && \
    git clone -b ${TAG} --depth=1 https://github.com/phonopy/phonopy.git /phonopy && \
    SETUPTOOLS_SCM_PRETEND_VERSION=${VERSION} /opt/venv/bin/pip install --no-cache-dir \
      -i https://repo.huaweicloud.com/repository/pypi/simple \
      /phonopy && \
    rm -rf /phonopy

FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

RUN dnf install -y python3 libstdc++ \
      openssl-libs libffi zlib bzip2-libs xz-libs \
      ncurses-libs readline sqlite-libs && \
    dnf clean all && rm -rf /var/cache/dnf

COPY --from=builder /opt/python /opt/python
COPY --from=builder /opt/venv /opt/venv

ENV PATH=/opt/venv/bin:$PATH \
    VIRTUAL_ENV=/opt/venv \
    LANG=C.UTF-8

WORKDIR /workspace

USER root

CMD ["/bin/bash"]
