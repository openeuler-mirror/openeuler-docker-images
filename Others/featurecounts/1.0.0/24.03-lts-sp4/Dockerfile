ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=1.0.0
ARG TARGETARCH

RUN dnf install -y \
      curl ca-certificates \
      tar gzip && \
    dnf clean all

WORKDIR /opt/rustqc

RUN case "${TARGETARCH}" in \
      amd64) ARCH=x86_64; SHA256=55cf3cbbda5affcb1ba588e8fe97ea0d5220fe3ccd297ef7e4aca35bc99bf358 ;; \
      arm64) ARCH=aarch64; SHA256=0a488d6064601656ca45540ec8caf3c9dd6c6f9b3bf7fd40331d436ed6b230be ;; \
      *) echo "Unsupported architecture: ${TARGETARCH}" >&2; exit 1 ;; \
    esac && \
    curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o rustqc.tar.gz \
      "https://github.com/seqeralabs/RustQC/releases/download/v${VERSION}/rustqc-linux-${ARCH}.tar.gz" && \
    echo "${SHA256}  rustqc.tar.gz" | sha256sum -c - && \
    tar -xzf rustqc.tar.gz --strip-components=1 && \
    install -Dm755 rustqc /usr/local/bin/rustqc && \
    rm -f rustqc.tar.gz

FROM ${BASE}

ARG VERSION=1.0.0

RUN dnf install -y libgcc && \
    dnf clean all

COPY --from=builder /usr/local/bin/rustqc /usr/local/bin/rustqc
COPY --from=builder /opt/rustqc/LICENSE /usr/local/share/licenses/rustqc/LICENSE

WORKDIR /workspace
USER root

CMD ["rustqc", "--version"]
