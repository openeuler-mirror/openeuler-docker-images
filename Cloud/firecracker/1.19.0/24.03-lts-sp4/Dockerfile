ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG TARGETARCH
ARG VERSION=1.19.0

WORKDIR /build

RUN set -eux; \
    case "${TARGETARCH}" in \
      amd64) arch=x86_64 ;; \
      arm64) arch=aarch64 ;; \
      *) echo "Unsupported architecture: ${TARGETARCH}" >&2; exit 1 ;; \
    esac; \
    archive="firecracker-v${VERSION}-${arch}.tgz"; \
    base_url="https://github.com/firecracker-microvm/firecracker/releases/download/v${VERSION}/${archive}"; \
    curl -fsSL --connect-timeout 30 --retry 3 --retry-delay 5 -o "${archive}" "${base_url}"; \
    curl -fsSL --connect-timeout 30 --retry 3 --retry-delay 5 -o "${archive}.sha256.txt" "${base_url}.sha256.txt"; \
    sha256sum -c "${archive}.sha256.txt"; \
    tar -xzf "${archive}"; \
    release_dir="release-v${VERSION}-${arch}"; \
    mkdir -p /out/bin /out/licenses; \
    cp "${release_dir}/firecracker-v${VERSION}-${arch}" /out/bin/firecracker; \
    cp "${release_dir}/jailer-v${VERSION}-${arch}" /out/bin/jailer; \
    cp "${release_dir}/snapshot-editor-v${VERSION}-${arch}" /out/bin/snapshot-editor; \
    cp "${release_dir}/cpu-template-helper-v${VERSION}-${arch}" /out/bin/cpu-template-helper; \
    cp "${release_dir}/rebase-snap-v${VERSION}-${arch}" /out/bin/rebase-snap; \
    cp "${release_dir}/seccompiler-bin-v${VERSION}-${arch}" /out/bin/seccompiler-bin; \
    cp "${release_dir}/LICENSE" "${release_dir}/NOTICE" "${release_dir}/THIRD-PARTY" /out/licenses/

FROM ${BASE}

COPY --from=builder /out/bin/ /usr/local/bin/
COPY --from=builder /out/licenses/ /usr/share/licenses/firecracker/

USER root

CMD ["firecracker", "--version"]
