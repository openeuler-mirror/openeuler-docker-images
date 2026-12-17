ARG BASE=openeuler/python:3.13.4-oe2403sp4

FROM ${BASE} AS builder

ARG VERSION=1.0.2
ARG PYTHON_VERSION=3.13.4
ARG PYTHON_PPTX_SHA256=160838e0b8565a8b1f67947675886e9fea18aa5e795db7ae531606d68e785cba

RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o /tmp/python_pptx-${VERSION}-py3-none-any.whl \
      https://files.pythonhosted.org/packages/d9/4f/00be2196329ebbff56ce564aa94efb0fbc828d00de250b1980de1a34ab49/python_pptx-${VERSION}-py3-none-any.whl && \
    echo "${PYTHON_PPTX_SHA256}  /tmp/python_pptx-${VERSION}-py3-none-any.whl" | sha256sum -c - && \
    pip install --no-cache-dir \
      --index-url https://pypi.org/simple \
      --only-binary=:all: \
      --root=/opt/python-pptx-root \
      --prefix=/usr/local/python${PYTHON_VERSION} \
      Pillow==11.3.0 \
      XlsxWriter==3.2.5 \
      lxml==5.4.0 \
      typing-extensions==4.12.2 \
      /tmp/python_pptx-${VERSION}-py3-none-any.whl && \
    rm -f /tmp/python_pptx-${VERSION}-py3-none-any.whl

FROM ${BASE}

ARG VERSION=1.0.2

COPY --from=builder /opt/python-pptx-root/usr/local/python3.13.4/ /usr/local/python3.13.4/

RUN python3 -c "import pptx, PIL, xlsxwriter, lxml, typing_extensions; assert pptx.__version__ == '${VERSION}', pptx.__version__"

WORKDIR /workspace

USER root

CMD ["python3"]
