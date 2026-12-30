ARG BASE=openeuler/python:3.13.4-oe2403sp4

FROM ${BASE} AS builder

ARG VERSION=4.4.0
ARG PYTHON_VERSION=3.13.4

RUN set -eux; \
    ARCH="$(uname -m)"; \
    case "${ARCH}" in \
      x86_64|amd64) \
        WHEEL="falcon-${VERSION}-cp313-cp313-manylinux2014_x86_64.manylinux_2_17_x86_64.manylinux_2_28_x86_64.whl"; \
        URL="https://files.pythonhosted.org/packages/c6/01/e3c54f73a7f11cee60adee7045e6a30a69e64417576c03ab48b28108cdbf/${WHEEL}"; \
        SHA256="466c30056ea58afc08f03355900d2aa2beb025dffa1d85eb504b1be755a74833"; \
        ;; \
      aarch64|arm64) \
        WHEEL="falcon-${VERSION}-cp313-cp313-manylinux2014_aarch64.manylinux_2_17_aarch64.manylinux_2_28_aarch64.whl"; \
        URL="https://files.pythonhosted.org/packages/23/b6/213b7e1b8e03308487e14b367b0fe19afd8a77b7da3cf16b7f11e3ebdf73/${WHEEL}"; \
        SHA256="395b21519329869f09e9ef28f2a31c04b3de980e1a38820d494f7ebed837ddca"; \
        ;; \
      *) \
        echo "Unsupported architecture: ${ARCH}" >&2; \
        exit 1; \
        ;; \
    esac; \
    curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o "/tmp/${WHEEL}" "${URL}"; \
    echo "${SHA256}  /tmp/${WHEEL}" | sha256sum -c -; \
    pip install --no-cache-dir --no-deps --root=/opt/falcon-root \
      --prefix=/usr/local/python${PYTHON_VERSION} "/tmp/${WHEEL}"; \
    rm -f "/tmp/${WHEEL}"

FROM ${BASE}

ARG VERSION=4.4.0

COPY --from=builder /opt/falcon-root/usr/local/python3.13.4/ /usr/local/python3.13.4/

RUN python3 -c "import falcon; assert falcon.__version__ == '${VERSION}', falcon.__version__"

WORKDIR /workspace

USER root

CMD ["python3"]
