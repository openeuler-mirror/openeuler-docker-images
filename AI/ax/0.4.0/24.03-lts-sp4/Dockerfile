FROM openeuler/openeuler:24.03-lts-sp4 AS builder

ARG VERSION=0.4.0
ARG TARGETARCH
ARG GO_VERSION=1.27.4

RUN dnf install -y \
      curl tar gzip \
      git ca-certificates && \
    dnf clean all

RUN ARCH="${TARGETARCH:-$(uname -m)}"; \
    case "$ARCH" in \
      amd64|x86_64) GO_ARCH=amd64; GO_SHA256=7226736c2339719cda28fbf3a54d71aa63bcefe376e98cef00034268dab24840 ;; \
      arm64|aarch64) GO_ARCH=arm64; GO_SHA256=3392582988a273a87ab5043ee1b2c9c17a2c3c00580bf9326c47a2e0aaaeac92 ;; \
      *) echo "unsupported architecture: $ARCH" >&2; exit 1 ;; \
    esac; \
    curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o /tmp/go.tar.gz "https://go.dev/dl/go${GO_VERSION}.linux-${GO_ARCH}.tar.gz" && \
    echo "${GO_SHA256}  /tmp/go.tar.gz" | sha256sum -c - && \
    tar -C /usr/local -xzf /tmp/go.tar.gz && \
    rm -f /tmp/go.tar.gz

ENV PATH=/usr/local/go/bin:$PATH \
    GOTOOLCHAIN=local \
    GOPROXY=https://goproxy.cn,https://proxy.golang.org,direct \
    CGO_ENABLED=0

WORKDIR /src

RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o /tmp/ax.tar.gz "https://github.com/google/ax/archive/refs/tags/v${VERSION}.tar.gz" && \
    tar -xzf /tmp/ax.tar.gz --strip-components=1 -C /src && \
    rm -f /tmp/ax.tar.gz

RUN mkdir -p /out && \
    go build -trimpath -ldflags="-s -w -X github.com/google/ax/internal/version.Version=v${VERSION}" -o /out/ax ./cmd/ax && \
    go build -trimpath -ldflags="-s -w -X github.com/google/ax/internal/version.Version=v${VERSION}" -o /out/ax-server ./cmd/ax-server

FROM openeuler/openeuler:24.03-lts-sp4

ARG VERSION=0.4.0

LABEL author="openEuler CloudNative SIG" description="AX (Agent Executor) agentic orchestration runtime, ax-server and ax CLI"

RUN dnf install -y \
      ca-certificates curl && \
    dnf clean all

COPY --from=builder /out/ax /usr/local/bin/ax
COPY --from=builder /out/ax-server /usr/local/bin/ax-server

WORKDIR /workspace

USER root

EXPOSE 8080 9090

HEALTHCHECK --interval=30s --timeout=10s --start-period=10s --retries=3 \
    CMD curl -fsS http://127.0.0.1:8080/healthz || exit 1

ENTRYPOINT ["/usr/local/bin/ax-server"]
