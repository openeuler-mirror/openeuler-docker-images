ARG BASE=openeuler/openeuler:24.03-lts-sp4

FROM ${BASE} AS builder

ARG VERSION=6.6.2
ARG TARGETARCH
ARG TORNADO_AMD64_SHA256=5fa3f777a5679422e6147a730cc6fec4eb08affc2683716e6e3a297e18b2c4eb
ARG TORNADO_ARM64_SHA256=e8b69793d35ed2a4fae44062ef97a48639c48a58a73bc4d2e5f862ca74345a8f

RUN dnf install -y \
      curl \
      python3-pip \
    && dnf clean all

RUN case "${TARGETARCH}" in \
      amd64) \
        URL="https://files.pythonhosted.org/packages/58/61/b7357f06f1cc45b0505d2fe0d2c227a4a5ee9b48593c8e3f151794fd6b1b/tornado-${VERSION}-cp311-abi3-manylinux1_x86_64.manylinux_2_28_x86_64.manylinux_2_5_x86_64.whl"; \
        SHA256="${TORNADO_AMD64_SHA256}" ;; \
      arm64) \
        URL="https://files.pythonhosted.org/packages/0a/04/9f39029350d4b51abff74c4f7c2260999b298b92f47a817f34094fbe9087/tornado-${VERSION}-cp311-abi3-manylinux2014_aarch64.manylinux_2_17_aarch64.manylinux_2_28_aarch64.whl"; \
        SHA256="${TORNADO_ARM64_SHA256}" ;; \
      *) \
        echo "Unsupported architecture: ${TARGETARCH}" >&2; exit 1 ;; \
    esac && \
    WHL="/tmp/$(basename "${URL}")" && \
    curl -fSL --connect-timeout 30 --max-time 300 --retry 3 --retry-delay 5 \
      -o "${WHL}" "${URL}" && \
    echo "${SHA256}  ${WHL}" | sha256sum -c - && \
    python3 -m pip install --no-cache-dir --no-deps \
      --prefix=/usr/local \
      "${WHL}" && \
    rm -f "${WHL}"

FROM ${BASE}

ARG VERSION=6.6.2

COPY --from=builder /usr/local/lib64/ /usr/local/lib64/

RUN python3 -c "import tornado; assert tornado.version == '${VERSION}', tornado.version"

WORKDIR /workspace

USER root

CMD ["python3"]
