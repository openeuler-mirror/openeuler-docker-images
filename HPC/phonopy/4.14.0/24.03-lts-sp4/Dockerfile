ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=4.14.0
ARG TAG=v${VERSION}

RUN dnf install -y \
      git make \
      gcc gcc-c++ \
      python3 python3-devel python3-pip && \
    dnf clean all && rm -rf /var/cache/dnf

RUN python3 -m venv /opt/venv && \
    git clone -b ${TAG} --depth=1 https://github.com/phonopy/phonopy.git /phonopy && \
    SETUPTOOLS_SCM_PRETEND_VERSION=${VERSION} /opt/venv/bin/pip install --no-cache-dir \
      -i https://repo.huaweicloud.com/repository/pypi/simple \
      /phonopy && \
    rm -rf /phonopy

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
