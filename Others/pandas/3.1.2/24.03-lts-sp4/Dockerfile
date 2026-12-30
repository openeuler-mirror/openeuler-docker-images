ARG BASE=openeuler/python:3.13.4-oe2403sp4

FROM ${BASE} AS builder

ARG VERSION=3.1.2
ARG PYTHON_VERSION=3.13.4
ARG NUMPY_VERSION=2.5.5
ARG PYTHON_DATEUTIL_VERSION=2.9.0.post0
ARG SIX_VERSION=1.17.0
ARG PANDAS_SHA256_X86_64=8b019b0f4875226840cd5ccaed037214f3498f11a28429b62e0d484686ca194f
ARG PANDAS_SHA256_AARCH64=e15d65b03cd50a3fbb8a5853f1464ab46a601c0268f3ea62bc50ef1a8e57b5b4
ARG NUMPY_SHA256_X86_64=824025655df929268bfe6b47ed91a00d14209a6f760847cf150be446829e1ce4
ARG NUMPY_SHA256_AARCH64=ae2b8285d0b4eed24739c3ca9ec0fa424a0247489c01e1d5fe2815a599e11d33
ARG PYTHON_DATEUTIL_SHA256=a8b2bc7bffae282281c8140a97d3aa9c14da0b136dfe83f850eea9a5f7470427
ARG SIX_SHA256=4721f391ed90541fddacab5acf947aa0d3dc7d27b2e1e8eda2be8970586c3274

RUN set -eux; \
    ARCH="$(uname -m)"; \
    case "${ARCH}" in \
      x86_64|amd64) \
        PANDAS_WHEEL="pandas-${VERSION}-cp313-cp313-manylinux_2_24_x86_64.manylinux_2_28_x86_64.whl"; \
        PANDAS_URL="https://files.pythonhosted.org/packages/74/7e/2bfa9e23353796bd3a2bae1056916de6bcf03eeef7f1dde9d01964d36f22/${PANDAS_WHEEL}"; \
        PANDAS_SHA256="${PANDAS_SHA256_X86_64}"; \
        NUMPY_WHEEL="numpy-${NUMPY_VERSION}-cp313-cp313-manylinux_2_27_x86_64.manylinux_2_28_x86_64.whl"; \
        NUMPY_URL="https://files.pythonhosted.org/packages/40/d6/68dd5a83914bbcaf32b3165993f7955979916708cb0156d1e28231e18803/${NUMPY_WHEEL}"; \
        NUMPY_SHA256="${NUMPY_SHA256_X86_64}"; \
        ;; \
      aarch64|arm64) \
        PANDAS_WHEEL="pandas-${VERSION}-cp313-cp313-manylinux_2_24_aarch64.manylinux_2_28_aarch64.whl"; \
        PANDAS_URL="https://files.pythonhosted.org/packages/1a/b2/d39ef624f5f7391b907febfd2a929406f01b6db9c9c5ed2e637325a5fd44/${PANDAS_WHEEL}"; \
        PANDAS_SHA256="${PANDAS_SHA256_AARCH64}"; \
        NUMPY_WHEEL="numpy-${NUMPY_VERSION}-cp313-cp313-manylinux_2_27_aarch64.manylinux_2_28_aarch64.whl"; \
        NUMPY_URL="https://files.pythonhosted.org/packages/57/06/de83b859944409bb9058bc6110581a3d7fc1f54d6df1222744911d7f6b19/${NUMPY_WHEEL}"; \
        NUMPY_SHA256="${NUMPY_SHA256_AARCH64}"; \
        ;; \
      *) \
        echo "Unsupported architecture: ${ARCH}" >&2; \
        exit 1; \
        ;; \
    esac; \
    PYTHON_DATEUTIL_WHEEL="python_dateutil-${PYTHON_DATEUTIL_VERSION}-py2.py3-none-any.whl"; \
    SIX_WHEEL="six-${SIX_VERSION}-py2.py3-none-any.whl"; \
    mkdir -p /tmp/wheels; \
    curl -fSL --connect-timeout 30 --max-time 300 --retry 3 --retry-delay 5 \
      -o "/tmp/wheels/${PANDAS_WHEEL}" "${PANDAS_URL}"; \
    curl -fSL --connect-timeout 30 --max-time 300 --retry 3 --retry-delay 5 \
      -o "/tmp/wheels/${NUMPY_WHEEL}" "${NUMPY_URL}"; \
    curl -fSL --connect-timeout 30 --max-time 300 --retry 3 --retry-delay 5 \
      -o "/tmp/wheels/${PYTHON_DATEUTIL_WHEEL}" \
      "https://files.pythonhosted.org/packages/ec/57/56b9bcc3c9c6a792fcbaf139543cee77261f3651ca9da0c93f5c1221264b/${PYTHON_DATEUTIL_WHEEL}"; \
    curl -fSL --connect-timeout 30 --max-time 300 --retry 3 --retry-delay 5 \
      -o "/tmp/wheels/${SIX_WHEEL}" \
      "https://files.pythonhosted.org/packages/b7/ce/149a00dd41f10bc29e5921b496af8b574d8413afcd5e30dfa0ed46c2cc5e/${SIX_WHEEL}"; \
    echo "${PANDAS_SHA256}  /tmp/wheels/${PANDAS_WHEEL}" | sha256sum -c -; \
    echo "${NUMPY_SHA256}  /tmp/wheels/${NUMPY_WHEEL}" | sha256sum -c -; \
    echo "${PYTHON_DATEUTIL_SHA256}  /tmp/wheels/${PYTHON_DATEUTIL_WHEEL}" | sha256sum -c -; \
    echo "${SIX_SHA256}  /tmp/wheels/${SIX_WHEEL}" | sha256sum -c -; \
    pip install --no-cache-dir --no-deps \
      --root=/opt/pandas-root \
      --prefix=/usr/local/python${PYTHON_VERSION} \
      "/tmp/wheels/${SIX_WHEEL}" \
      "/tmp/wheels/${PYTHON_DATEUTIL_WHEEL}" \
      "/tmp/wheels/${NUMPY_WHEEL}" \
      "/tmp/wheels/${PANDAS_WHEEL}"; \
    rm -rf /tmp/wheels

FROM ${BASE}

ARG VERSION=3.1.2
ARG NUMPY_VERSION=2.5.5
ARG PYTHON_DATEUTIL_VERSION=2.9.0.post0

COPY --from=builder /opt/pandas-root/usr/local/python3.13.4/ /usr/local/python3.13.4/

RUN python3 -c "import pandas, numpy, dateutil; assert pandas.__version__ == '${VERSION}', pandas.__version__; assert numpy.__version__ == '${NUMPY_VERSION}', numpy.__version__; assert dateutil.__version__ == '${PYTHON_DATEUTIL_VERSION}', dateutil.__version__; print(pandas.DataFrame({'a': [1, 2]}).to_dict())"

WORKDIR /workspace

USER root

CMD ["python3"]
