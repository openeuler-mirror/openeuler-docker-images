ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM rust:1.85-alpine AS builder
ARG TARGETARCH
ARG VERSION=20261216.1
ARG SOURCE_TAG=kernel-release-20261216-1
RUN set -eux; \
    arch="${TARGETARCH:-$(apk --print-arch)}"; \
    case "${arch}" in \
      amd64|x86_64) rust_target=x86_64-unknown-linux-musl;; \
      arm64|aarch64) rust_target=aarch64-unknown-linux-musl;; \
      *) echo "unsupported TARGETARCH: ${arch}" >&2; exit 1;; \
    esac; \
    echo "${rust_target}" > /etc/rust-target; \
    apk add --no-cache musl-dev ca-certificates curl; \
    rustup target add "${rust_target}"
RUN set -eux; \
    curl -fsSL --connect-timeout 30 --retry 3 --retry-delay 5 --max-time 600 \
      -o /tmp/cubesandbox.tar.gz \
      "https://github.com/tencentcloud/cubesandbox/archive/refs/tags/${SOURCE_TAG}.tar.gz"; \
    mkdir -p /src; \
    tar -xzf /tmp/cubesandbox.tar.gz --strip-components=1 -C /src; \
    rm -f /tmp/cubesandbox.tar.gz
WORKDIR /src/CubeAPI
ENV CUBE_VERSION=${VERSION} \
    CUBE_COMMIT=${SOURCE_TAG} \
    CUBE_BUILD_TIME=unknown
RUN set -eux; \
    rust_target="$(cat /etc/rust-target)"; \
    cargo build --release --locked --target "${rust_target}" --bin cube-api; \
    install -Dm0755 "target/${rust_target}/release/cube-api" /out/cube-api; \
    test "$(stat -c%s /out/cube-api)" -gt 5000000; \
    /out/cube-api --help 2>&1 | grep -qi 'cube-api'

FROM ${BASE}
ARG VERSION=20261216.1
RUN dnf install -y \
      ca-certificates curl tzdata \
      shadow-utils && \
    dnf clean all && \
    groupadd -r cube && \
    useradd -r -g cube cube && \
    mkdir -p /var/log/cube-api && \
    chown -R cube:cube /var/log/cube-api && \
    ln -snf /usr/share/zoneinfo/Asia/Shanghai /etc/localtime && \
    echo "Asia/Shanghai" > /etc/timezone
COPY --from=builder --chmod=0755 /out/cube-api /usr/local/bin/cube-api
ENV LOG_DIR=/var/log/cube-api \
    CUBE_API_BIND=0.0.0.0:3000
USER cube
EXPOSE 3000
STOPSIGNAL SIGTERM
HEALTHCHECK --interval=10s --timeout=3s --retries=3 --start-period=10s \
    CMD curl -fsS http://127.0.0.1:3000/health
ENTRYPOINT ["cube-api"]
