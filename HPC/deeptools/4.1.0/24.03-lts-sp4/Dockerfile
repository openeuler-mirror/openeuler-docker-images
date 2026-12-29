ARG BASE=openeuler/python:3.13.4-oe2403sp4
FROM ${BASE} AS builder

ARG VERSION=4.1.0
ARG PYTHON_VERSION=3.13.4

RUN dnf install -y \
      gcc gcc-c++ make \
      zlib-devel libcurl-devel \
      openssl-devel && \
    dnf clean all && rm -rf /var/cache/dnf

RUN pip install --no-cache-dir \
      --index-url https://pypi.org/simple \
      --retries 5 --timeout 60 \
      --root=/opt/deeptools-root \
      --prefix=/usr/local/python${PYTHON_VERSION} \
      deeptools==${VERSION} \
      numpy==2.6.0 \
      scipy==1.18.1 \
      matplotlib==3.11.2 \
      pysam==0.24.1 \
      pyBigWig==0.3.30 \
      deeptoolsintervals==0.1.9 \
      maturin==1.17.3 && \
    rm -rf /root/.cache/pip

FROM ${BASE}

ARG VERSION=4.1.0
ARG PYTHON_VERSION=3.13.4

RUN dnf install -y \
      libcurl zlib \
      openssl-libs && \
    dnf clean all && rm -rf /var/cache/dnf

COPY --from=builder /opt/deeptools-root/usr/local/python${PYTHON_VERSION}/ /usr/local/python${PYTHON_VERSION}/

RUN python3 -c "import importlib.metadata; assert importlib.metadata.version('deeptools') == '${VERSION}'" && \
    deeptools --version

WORKDIR /workspace

USER root

CMD ["/bin/bash"]
