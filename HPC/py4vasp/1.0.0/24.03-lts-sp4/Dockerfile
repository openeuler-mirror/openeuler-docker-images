ARG BASE=openeuler/openeuler:24.03-lts-sp4

FROM ${BASE} AS builder

ARG VERSION=1.0.0

RUN dnf install -y \
      python3 python3-pip python3-devel \
      gcc gcc-c++ make \
      hdf5-devel \
      curl ca-certificates && \
    dnf clean all

RUN curl -fSL --connect-timeout 30 --retry 3 \
      -o /tmp/py4vasp.tar.gz \
      https://github.com/vasp-dev/py4vasp/archive/refs/tags/v${VERSION}.tar.gz && \
    mkdir -p /tmp/py4vasp-src && \
    tar -xzf /tmp/py4vasp.tar.gz -C /tmp/py4vasp-src --strip-components=1 && \
    rm -f /tmp/py4vasp.tar.gz

RUN python3 -m venv /opt/venv && \
    /opt/venv/bin/pip install --no-cache-dir --timeout 60 --retries 3 \
      -i https://pypi.org/simple "/tmp/py4vasp-src[all]" && \
    /opt/venv/bin/pip install --no-cache-dir --timeout 60 --retries 3 \
      --no-deps -i https://pypi.org/simple /tmp/py4vasp-src/packages/py4vasp

FROM ${BASE}

ARG VERSION=1.0.0

RUN dnf install -y \
      python3 \
      hdf5 \
      libgomp && \
    dnf clean all

COPY --from=builder /opt/venv /opt/venv

ENV PATH=/opt/venv/bin:${PATH}

WORKDIR /data

USER root

CMD ["/bin/bash"]
