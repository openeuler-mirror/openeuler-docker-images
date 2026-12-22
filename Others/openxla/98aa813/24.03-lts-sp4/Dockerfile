ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=98aa8133a3a45c85d46ddbe5dd85ec9e6ae1d47d

RUN dnf install -y \
      git \
      ca-certificates \
    && dnf clean all \
    && rm -rf /var/cache/dnf

RUN set -eux; \
    git init /xla/xla; \
    git -C /xla/xla remote add origin https://github.com/openxla/xla.git; \
    for attempt in 1 2 3; do \
      if timeout 600 git -C /xla/xla -c http.lowSpeedLimit=1000 -c http.lowSpeedTime=60 fetch --depth 1 origin "${VERSION}"; then \
        break; \
      fi; \
      if [ "${attempt}" = "3" ]; then \
        exit 1; \
      fi; \
      sleep 5; \
    done; \
    git -C /xla/xla checkout FETCH_HEAD; \
    test "$(git -C /xla/xla rev-parse HEAD)" = "${VERSION}"; \
    git -C /xla/xla remote remove origin

FROM ${BASE}

ARG TARGETARCH
ARG VERSION=98aa8133a3a45c85d46ddbe5dd85ec9e6ae1d47d

RUN dnf install -y \
      gcc gcc-c++ make cmake \
      python3 python3-pip python3-devel \
      git curl unzip which patch findutils tar xz \
      java-11-openjdk-devel \
      libstdc++-devel openssl-devel zlib-devel \
      ca-certificates \
    && dnf clean all \
    && rm -rf /var/cache/dnf

RUN set -eu; \
    case "${TARGETARCH}" in \
      amd64) BAZELISK_SHA256=a110a613ac57081482348b9fa1719ede1fc9bb45a010f82f15eaeb1e9b657e29 ;; \
      arm64) BAZELISK_SHA256=3b018a6a48eabd29f0bdb27d90bbcfd1cce0f3fedb13018be2bb243b1d83dd24 ;; \
      *) echo "Unsupported architecture: ${TARGETARCH}" >&2; exit 1 ;; \
    esac; \
    curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o /usr/local/bin/bazelisk \
      "https://github.com/bazelbuild/bazelisk/releases/download/v1.22.0/bazelisk-linux-${TARGETARCH}" && \
    echo "${BAZELISK_SHA256}  /usr/local/bin/bazelisk" | sha256sum -c - && \
    chmod +x /usr/local/bin/bazelisk && \
    ln -sf /usr/local/bin/bazelisk /usr/local/bin/bazel

COPY --from=builder /xla/xla /xla/xla

WORKDIR /xla/xla

ENV USE_BAZEL_VERSION=8.8.2

RUN mkdir -p /usr/local/share/licenses/openxla \
    && cp LICENSE /usr/local/share/licenses/openxla/LICENSE \
    && test "$(cat .bazelversion)" = "8.8.2" \
    && python3 ./configure.py --backend=CPU

USER root

CMD ["/bin/bash"]
