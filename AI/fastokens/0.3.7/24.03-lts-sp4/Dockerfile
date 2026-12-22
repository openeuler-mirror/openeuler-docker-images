ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=0.3.7
ARG TARGETARCH

RUN set -eux; \
    case "${TARGETARCH}" in \
      amd64) url="https://files.pythonhosted.org/packages/e0/37/0f99bb7c5eb223de831d0c353500e006783dc6885462e8b15d22dcc18ef9/fastokens-0.3.7-cp39-abi3-manylinux2014_x86_64.manylinux_2_17_x86_64.whl"; sha="6ad522f19802d998d9588227aa09a169a87118eb0c83b2c212b45516b35dbff2" ;; \
      arm64) url="https://files.pythonhosted.org/packages/35/ed/d1322eccd3c9c61566dca0bd4386036b0792a87434ad6a0379a38ce291bd/fastokens-0.3.7-cp39-abi3-manylinux_2_28_aarch64.whl"; sha="73ae8ab4a7c09b7912596c70263b3f72b45e49b28d31e15722fb8ca32fa3ac2e" ;; \
      *) echo "unsupported architecture: ${TARGETARCH}" >&2; exit 1 ;; \
    esac; \
    curl -fsSL --connect-timeout 30 --max-time 300 --retry 3 -o /tmp/fastokens.whl "${url}"; \
    echo "${sha}  /tmp/fastokens.whl" | sha256sum -c -; \
    mkdir -p /opt/fastokens/site-packages; \
    python3 -m zipfile -e /tmp/fastokens.whl /opt/fastokens/site-packages; \
    rm -f /tmp/fastokens.whl

FROM ${BASE}

ARG VERSION=0.3.7

LABEL author="openEuler CloudNative SIG" description="fastokens ${VERSION}: fast BPE tokenizer for open-weight LLMs"

COPY --from=builder /opt/fastokens/site-packages /opt/fastokens/site-packages

ENV PYTHONPATH=/opt/fastokens/site-packages

USER root

CMD ["/bin/bash"]
