ARG BASE=openeuler/python:3.13.4-oe2403sp4

FROM ${BASE} AS builder

ARG VERSION=7.2.20
ARG PYTHON_VERSION=3.13.4
ARG MINIO_SHA256=eb33dd2fb80e04c3726a76b13241c6be3c4c46f8d81e1d58e757786f6501897e

RUN curl -fSL --connect-timeout 30 --max-time 300 --retry 3 --retry-delay 5 \
      -o /tmp/minio-${VERSION}-py3-none-any.whl \
      https://files.pythonhosted.org/packages/3e/9a/b697530a882588a84db616580f2ba5d1d515c815e11c30d219145afeec87/minio-${VERSION}-py3-none-any.whl && \
    echo "${MINIO_SHA256}  /tmp/minio-${VERSION}-py3-none-any.whl" | sha256sum -c - && \
    pip install --no-cache-dir --only-binary=:all: \
      --index-url https://pypi.org/simple \
      --root=/opt/minio-root \
      --prefix=/usr/local/python${PYTHON_VERSION} \
      argon2-cffi==25.1.0 \
      argon2-cffi-bindings==26.2.0 \
      certifi==2026.11.20 \
      cffi==2.1.1 \
      pycparser==3.12 \
      pycryptodome==4.8.1 \
      typing-extensions==4.16.0 \
      urllib3==2.8.1 \
      /tmp/minio-${VERSION}-py3-none-any.whl && \
    rm -f /tmp/minio-${VERSION}-py3-none-any.whl

FROM ${BASE}

ARG VERSION=7.2.20

COPY --from=builder /opt/minio-root/usr/local/python3.13.4/ /usr/local/python3.13.4/

RUN python3 -c "import minio, certifi, urllib3, argon2, Crypto, typing_extensions; assert minio.__version__ == '${VERSION}', minio.__version__"

WORKDIR /workspace

USER root

CMD ["python3"]
