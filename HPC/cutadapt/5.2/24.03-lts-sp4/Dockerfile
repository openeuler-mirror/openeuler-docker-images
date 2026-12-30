ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=5.2

RUN dnf install -y \
        python3 python3-pip python3-devel \
        gcc gcc-c++ make \
        curl tar gzip \
        zlib-devel && \
    dnf clean all && rm -rf /var/cache/dnf

RUN curl -fSL --connect-timeout 30 --retry 3 \
        -o /tmp/cutadapt.tar.gz \
        https://github.com/marcelm/cutadapt/archive/refs/tags/v${VERSION}.tar.gz && \
    tar -xzf /tmp/cutadapt.tar.gz -C /tmp && \
    rm -f /tmp/cutadapt.tar.gz && \
    python3 -m venv /opt/venv && \
    SETUPTOOLS_SCM_PRETEND_VERSION_FOR_CUTADAPT=${VERSION} /opt/venv/bin/pip install --no-cache-dir \
        -i https://pypi.tuna.tsinghua.edu.cn/simple \
        --extra-index-url https://pypi.org/simple \
        /tmp/cutadapt-${VERSION} && \
    rm -rf /tmp/cutadapt-${VERSION}

FROM ${BASE}

RUN dnf install -y python3 && \
    dnf clean all && rm -rf /var/cache/dnf

COPY --from=builder /opt/venv /opt/venv

ENV PATH=/opt/venv/bin:$PATH \
    VIRTUAL_ENV=/opt/venv \
    LANG=C.UTF-8

WORKDIR /workspace

USER root

CMD ["/bin/bash"]
