ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=1.18.0
ARG TARGETARCH

RUN dnf install -y \
      curl tar gzip ca-certificates \
      coreutils && \
    dnf clean all

RUN set -eux; \
    case "${TARGETARCH:-$(uname -m)}" in \
      amd64|x86_64) ARCH=x86_64 ;; \
      arm64|aarch64) ARCH=aarch64 ;; \
      *) echo "unsupported architecture: ${TARGETARCH}" >&2; exit 1 ;; \
    esac; \
    BASE_URL="https://github.com/firecracker-microvm/firecracker/releases/download/v${VERSION}"; \
    TARBALL="firecracker-v${VERSION}-${ARCH}.tgz"; \
    curl -fsSL --connect-timeout 15 --retry 3 \
        -o "/tmp/${TARBALL}" "${BASE_URL}/${TARBALL}"; \
    curl -fsSL --connect-timeout 15 --retry 3 \
        -o "/tmp/${TARBALL}.sha256.txt" "${BASE_URL}/${TARBALL}.sha256.txt"; \
    cd /tmp; \
    sha256sum -c "${TARBALL}.sha256.txt"; \
    mkdir -p /out /opt/firecracker/bin /opt/firecracker/licenses; \
    tar -xzf "/tmp/${TARBALL}" -C /out --strip-components=1; \
    for bin in firecracker jailer cpu-template-helper snapshot-editor rebase-snap seccompiler-bin; do \
        install -Dm755 "/out/${bin}-v${VERSION}-${ARCH}" "/opt/firecracker/bin/${bin}"; \
    done; \
    install -Dm644 /out/LICENSE /opt/firecracker/licenses/LICENSE; \
    install -Dm644 /out/NOTICE /opt/firecracker/licenses/NOTICE; \
    install -Dm644 /out/THIRD-PARTY /opt/firecracker/licenses/THIRD-PARTY; \
    rm -rf /tmp/${TARBALL} /tmp/${TARBALL}.sha256.txt /out

FROM ${BASE}

COPY --from=builder /opt/firecracker/bin/ /usr/local/bin/
COPY --from=builder /opt/firecracker/licenses/ /usr/share/licenses/firecracker/

USER root

CMD ["firecracker", "--version"]
