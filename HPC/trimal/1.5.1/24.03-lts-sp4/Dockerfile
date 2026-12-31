ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=1.5.1
ARG TARGETARCH

RUN dnf install -y \
      curl ca-certificates \
    && dnf clean all \
    && rm -rf /var/cache/dnf

RUN set -eu; \
    case "${TARGETARCH}" in \
      amd64) ASSET="trimAl_Linux_x86-64.zip"; DIR="trimAl_Linux_x86-64"; SHA256="0e70e1aba9e2b7590993f3ff19834f2440574e1694d54f2fe56854284ef151a6" ;; \
      arm64) ASSET="trimAl_Linux_aarch64.zip"; DIR="trimAl_Linux_aarch64"; SHA256="1a9e8bfd10f701cdc6401c996186f65d14c69fec95982a46afb171b733557e27" ;; \
      *) echo "Unsupported architecture: ${TARGETARCH}"; exit 1 ;; \
    esac; \
    curl -fSL --connect-timeout 30 --max-time 300 --retry 3 --retry-delay 5 \
      -o /tmp/trimal.zip \
      "https://github.com/inab/trimal/releases/download/v${VERSION}/${ASSET}"; \
    echo "${SHA256}  /tmp/trimal.zip" | sha256sum -c -; \
    python3 -m zipfile -e /tmp/trimal.zip /tmp/trimal; \
    install -m 0755 \
      "/tmp/trimal/${DIR}/trimal" \
      "/tmp/trimal/${DIR}/readal" \
      "/tmp/trimal/${DIR}/statal" \
      /usr/local/bin/; \
    mkdir -p /usr/share/licenses/trimal; \
    curl -fSL --connect-timeout 30 --max-time 120 --retry 3 --retry-delay 5 \
      -o /usr/share/licenses/trimal/LICENSE \
      "https://raw.githubusercontent.com/inab/trimal/v${VERSION}/LICENSE"

FROM ${BASE}

COPY --from=builder /usr/local/bin/trimal /usr/local/bin/trimal
COPY --from=builder /usr/local/bin/readal /usr/local/bin/readal
COPY --from=builder /usr/local/bin/statal /usr/local/bin/statal
COPY --from=builder /usr/share/licenses/trimal/LICENSE /usr/share/licenses/trimal/LICENSE

USER root
WORKDIR /workspace
CMD ["/bin/bash"]
