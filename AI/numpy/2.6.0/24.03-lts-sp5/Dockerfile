FROM openeuler/openeuler:24.03-lts-sp5 AS builder

ARG VERSION=2.6.0
ARG PYTHON_VERSION=3.13.18
ARG UV_VERSION=0.13.15

ENV UV_PYTHON_INSTALL_DIR=/opt/python \
    UV_HTTP_TIMEOUT=300 \
    UV_HTTP_RETRIES=5 \
    PIP_DISABLE_PIP_VERSION_CHECK=1 \
    PIP_NO_CACHE_DIR=1

RUN dnf install -y python3-pip && dnf clean all

RUN pip install --no-cache-dir --timeout 60 --retries 5 \
      -i https://pypi.org/simple uv==${UV_VERSION}

RUN uv python install ${PYTHON_VERSION} && \
    uv venv --python ${PYTHON_VERSION} /opt/venv && \
    VIRTUAL_ENV=/opt/venv uv pip install \
      -i https://pypi.org/simple "numpy==${VERSION}"

FROM openeuler/openeuler:24.03-lts-sp5

ARG VERSION=2.6.0

LABEL author="openEuler CloudNative SIG" description="NumPy ${VERSION}: fundamental package for scientific computing with Python, running on Python 3.13"

COPY --from=builder /opt/python /opt/python
COPY --from=builder /opt/venv /opt/venv

ENV PATH=/opt/venv/bin:$PATH

USER root

CMD ["/bin/bash"]
