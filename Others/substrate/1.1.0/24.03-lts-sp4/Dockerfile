ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=1.1.0
ARG TARGETARCH

RUN dnf install -y \
      curl ca-certificates \
    && dnf clean all \
    && rm -rf /var/cache/dnf

WORKDIR /opt/substrate

RUN case "${TARGETARCH:-$(uname -m)}" in \
      amd64|x86_64) ARCH=amd64; SHA256=249ad8d16424c61bc03a941f47212de70288a212407b95084d058532bced320e ;; \
      arm64|aarch64) ARCH=arm64; SHA256=82f06112165fc7256b7721fbced6b10bce70caa815ff6e85c4d34e52cc0aeca0 ;; \
      *) echo "unsupported architecture: ${TARGETARCH}" >&2; exit 1 ;; \
    esac && \
    curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o kubectl-ate-linux-${ARCH} \
      "https://github.com/agent-substrate/substrate/releases/download/v${VERSION}/kubectl-ate-linux-${ARCH}" && \
    printf '%s  kubectl-ate-linux-%s\n' "${SHA256}" "${ARCH}" | sha256sum -c - && \
    install -Dm755 kubectl-ate-linux-${ARCH} /usr/local/bin/kubectl-ate && \
    curl -fSL --connect-timeout 30 --max-time 60 --retry 3 --retry-delay 5 \
      -o LICENSE \
      "https://raw.githubusercontent.com/agent-substrate/substrate/v${VERSION}/LICENSE"

FROM ${BASE}

ARG VERSION=1.1.0

RUN dnf install -y ca-certificates && \
    dnf clean all && \
    rm -rf /var/cache/dnf

COPY --from=builder /usr/local/bin/kubectl-ate /usr/local/bin/kubectl-ate
COPY --from=builder /opt/substrate/LICENSE /usr/local/share/licenses/substrate/LICENSE

RUN mkdir -p /usr/local/share/substrate && \
    printf '%s\n' "${VERSION}" > /usr/local/share/substrate/VERSION

ENV VERSION=${VERSION}

WORKDIR /workspace

USER root

CMD ["bash"]
