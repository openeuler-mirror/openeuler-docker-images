ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=2.14.0
ARG TARGETARCH

RUN case "${TARGETARCH}" in \
      amd64) SEQKIT_ARCH="amd64"; SEQKIT_MD5="a90e1933c2a3562a3177cf8ea319c498" ;; \
      arm64) SEQKIT_ARCH="arm64"; SEQKIT_MD5="4accd9491601b0b25d42261f71eb567d" ;; \
      *) echo "Unsupported architecture: ${TARGETARCH}"; exit 1 ;; \
    esac && \
    curl -fsSL --connect-timeout 30 --retry 3 -o /tmp/seqkit.tar.gz \
      "https://github.com/shenwei356/seqkit/releases/download/v${VERSION}/seqkit_linux_${SEQKIT_ARCH}.tar.gz" && \
    echo "${SEQKIT_MD5}  /tmp/seqkit.tar.gz" | md5sum -c - && \
    mkdir -p /tmp/seqkit && \
    tar -xzf /tmp/seqkit.tar.gz -C /tmp/seqkit && \
    install -m 0755 /tmp/seqkit/seqkit /usr/local/bin/seqkit && \
    rm -rf /tmp/seqkit /tmp/seqkit.tar.gz

FROM ${BASE}

ARG VERSION=2.14.0

COPY --from=builder /usr/local/bin/seqkit /usr/local/bin/seqkit

RUN seqkit version

WORKDIR /workspace
CMD ["/bin/bash"]
