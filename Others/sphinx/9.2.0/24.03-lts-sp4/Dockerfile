ARG BASE=openeuler/python:3.13.4-oe2403sp4

FROM ${BASE} AS builder

ARG VERSION=9.2.0
ARG PYTHON_VERSION=3.13.4
ARG SPHINX_SHA256=4c3ec13b612712c0d3ce4cbdd9e3eb91e68577e07a8e31f32f21cf178453578c

RUN curl -fSL --connect-timeout 30 --max-time 300 --retry 3 --retry-delay 5 \
      -o /tmp/sphinx-${VERSION}-py3-none-any.whl \
      https://files.pythonhosted.org/packages/c4/28/a0c50761cd215b7042f4bc617a6bc5c0cd7be62f75bc908e169e28a4d21e/sphinx-${VERSION}-py3-none-any.whl && \
    echo "${SPHINX_SHA256}  /tmp/sphinx-${VERSION}-py3-none-any.whl" | sha256sum -c - && \
    pip install --no-cache-dir --timeout 60 --retries 3 --root=/opt/sphinx-root \
      --prefix=/usr/local/python${PYTHON_VERSION} \
      --index-url https://pypi.org/simple \
      /tmp/sphinx-${VERSION}-py3-none-any.whl && \
    rm -f /tmp/sphinx-${VERSION}-py3-none-any.whl

FROM ${BASE}

ARG VERSION=9.2.0

COPY --from=builder /opt/sphinx-root/usr/local/python3.13.4/ /usr/local/python3.13.4/

RUN python3 -c "import sphinx; assert sphinx.__version__ == '${VERSION}', sphinx.__version__"

WORKDIR /workspace

USER root

CMD ["sphinx-build", "--version"]
