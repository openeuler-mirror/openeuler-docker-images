ARG BASE=openeuler/python:3.13.4-oe2403sp4

FROM ${BASE} AS builder

ARG VERSION=13.0.0
ARG PYTHON_VERSION=3.13.4

RUN set -eux; \
    ARCH="$(uname -m)"; \
    case "${ARCH}" in \
      x86_64|amd64) \
        WHEEL="pillow-${VERSION}-cp313-cp313-manylinux_2_27_x86_64.manylinux_2_28_x86_64.whl"; \
        URL="https://files.pythonhosted.org/packages/ef/fe/f5cdaa2d1c4086e757430f368c271a58ee29cfe7378e7ae7b9d964015c25/${WHEEL}"; \
        SHA256="5f56499c1a74d2b862beb0c33b8016f99d095858455df9d21583bbbc1c15b582"; \
        ;; \
      aarch64|arm64) \
        WHEEL="pillow-${VERSION}-cp313-cp313-manylinux_2_27_aarch64.manylinux_2_28_aarch64.whl"; \
        URL="https://files.pythonhosted.org/packages/fb/3c/cd0770e96d20bfd990db024bcbd43897ff3e88da1f4782cf90ea231b1d4f/${WHEEL}"; \
        SHA256="19b66ca0a4d25cc0200b381ce824c7ea090db61427315e73cfb05dbf1b35c369"; \
        ;; \
      *) \
        echo "Unsupported architecture: ${ARCH}" >&2; \
        exit 1; \
        ;; \
    esac; \
    curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o "/tmp/${WHEEL}" "${URL}"; \
    echo "${SHA256}  /tmp/${WHEEL}" | sha256sum -c -; \
    pip install --no-cache-dir --no-deps --root=/opt/pillow-root \
      --prefix=/usr/local/python${PYTHON_VERSION} "/tmp/${WHEEL}"; \
    rm -f "/tmp/${WHEEL}"

FROM ${BASE}

ARG VERSION=13.0.0

COPY --from=builder /opt/pillow-root/usr/local/python3.13.4/ /usr/local/python3.13.4/

RUN python3 -c "import PIL; assert PIL.__version__ == '${VERSION}', PIL.__version__"

WORKDIR /workspace

USER root

CMD ["python3"]
