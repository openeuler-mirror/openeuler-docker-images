ARG BASE=openeuler/python:3.13.4-oe2403sp4

FROM ${BASE} AS builder

ARG VERSION=3.1.5
ARG ET_XMLFILE_VERSION=2.0.0
ARG PYTHON_VERSION=3.13.4
ARG OPENPYXL_SHA256=5282c12b107bffeef825f4617dc029afaf41d0ea60823bbb665ef3079dc79de2
ARG ET_XMLFILE_SHA256=7a91720bc756843502c3b7504c77b8fe44217c85c537d85037f0f536151b2caa

RUN curl -fSL --connect-timeout 30 --max-time 300 --retry 3 --retry-delay 5 \
      -o /tmp/openpyxl-${VERSION}-py2.py3-none-any.whl \
      https://files.pythonhosted.org/packages/c0/da/977ded879c29cbd04de313843e76868e6e13408a94ed6b987245dc7c8506/openpyxl-${VERSION}-py2.py3-none-any.whl && \
    curl -fSL --connect-timeout 30 --max-time 300 --retry 3 --retry-delay 5 \
      -o /tmp/et_xmlfile-${ET_XMLFILE_VERSION}-py3-none-any.whl \
      https://files.pythonhosted.org/packages/c1/8b/5fe2cc11fee489817272089c4203e679c63b570a5aaeb18d852ae3cbba6a/et_xmlfile-${ET_XMLFILE_VERSION}-py3-none-any.whl && \
    echo "${OPENPYXL_SHA256}  /tmp/openpyxl-${VERSION}-py2.py3-none-any.whl" | sha256sum -c - && \
    echo "${ET_XMLFILE_SHA256}  /tmp/et_xmlfile-${ET_XMLFILE_VERSION}-py3-none-any.whl" | sha256sum -c - && \
    pip install --no-cache-dir --no-deps \
      --root=/opt/openpyxl-root \
      --prefix=/usr/local/python${PYTHON_VERSION} \
      /tmp/et_xmlfile-${ET_XMLFILE_VERSION}-py3-none-any.whl \
      /tmp/openpyxl-${VERSION}-py2.py3-none-any.whl && \
    rm -f /tmp/openpyxl-${VERSION}-py2.py3-none-any.whl \
      /tmp/et_xmlfile-${ET_XMLFILE_VERSION}-py3-none-any.whl

FROM ${BASE}

ARG VERSION=3.1.5

COPY --from=builder /opt/openpyxl-root/usr/local/python3.13.4/ /usr/local/python3.13.4/

RUN python3 -c "import openpyxl, et_xmlfile; assert openpyxl.__version__ == '${VERSION}', openpyxl.__version__"

WORKDIR /workspace

USER root

CMD ["python3"]
