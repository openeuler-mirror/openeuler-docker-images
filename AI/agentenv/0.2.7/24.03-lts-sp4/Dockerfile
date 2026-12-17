ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG TARGETARCH
ARG VERSION=0.2.7

RUN dnf install -y \
      ca-certificates curl \
      tar gzip && \
    dnf clean all

RUN set -eux; \
    ARCH="${TARGETARCH:-$(uname -m)}"; \
    case "${ARCH}" in \
      amd64|x86_64) ARCH_TAG="x86_64" ;; \
      arm64|aarch64) ARCH_TAG="aarch64" ;; \
      *) echo "unsupported architecture: ${ARCH}" >&2; exit 1 ;; \
    esac; \
    TARBALL="aenv-server-linux-${ARCH_TAG}.tar.gz"; \
    curl -fsSL --connect-timeout 30 --retry 5 --retry-delay 10 --retry-max-time 300 \
      -o "/tmp/${TARBALL}" \
      "https://github.com/kvcache-ai/AgentENV/releases/download/v${VERSION}/${TARBALL}"; \
    curl -fsSL --connect-timeout 30 --retry 5 --retry-delay 10 --retry-max-time 120 \
      -o /tmp/SHA256SUMS \
      "https://github.com/kvcache-ai/AgentENV/releases/download/v${VERSION}/SHA256SUMS"; \
    EXPECTED="$(awk -v f="${TARBALL}" '$2 == f {print $1}' /tmp/SHA256SUMS)"; \
    test -n "${EXPECTED}"; \
    echo "${EXPECTED}  /tmp/${TARBALL}" | sha256sum -c -; \
    mkdir -p /out; \
    tar --no-same-owner -xzf "/tmp/${TARBALL}" -C /out; \
    test -s /out/server; \
    test -s /out/ublk/uvm-ublk-daemon; \
    test -d /out/deps; \
    test -s /out/default.toml; \
    test -s /out/etc/overlaybd/overlaybd.json; \
    rm -f "/tmp/${TARBALL}" /tmp/SHA256SUMS

FROM ${BASE}

RUN dnf install -y \
      ca-certificates curl \
      e2fsprogs \
      iproute iptables \
      jq sudo \
      umoci zstd && \
    dnf clean all && \
    mkdir -p /etc/overlaybd /workspace/config /workspace/env

COPY --from=builder /out/server /server
COPY --from=builder /out/ublk/uvm-ublk-daemon /usr/local/bin/uvm-ublk-daemon
COPY --from=builder /out/deps /workspace/env/deps
COPY --from=builder /out/default.toml /workspace/config/default.toml
COPY --from=builder /out/etc/overlaybd/overlaybd.json /etc/overlaybd/overlaybd.json

ENV AENV_CONFIG_PATH=/workspace/config/default.toml \
    AENV_HOME_PATH=/workspace/env \
    AENV_VIRTUALIZATION_MODE=kvm \
    AENV_UBLK_DAEMON_BINARY_PATH=/usr/local/bin/uvm-ublk-daemon \
    API_ADDR=0.0.0.0:8000

WORKDIR /workspace

RUN /server --setup-only

EXPOSE 8000

HEALTHCHECK --interval=30s --timeout=5s --start-period=60s --retries=3 \
    CMD curl -fsS "http://127.0.0.1:$(echo "${API_ADDR}" | cut -d: -f2)/health" || exit 1

USER root

ENTRYPOINT ["/server"]
