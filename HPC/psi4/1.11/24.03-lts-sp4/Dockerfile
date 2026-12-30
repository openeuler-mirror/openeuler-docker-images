ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=1.11
ARG TARGETARCH
ARG MINIFORGE_VERSION=26.3.2-3

RUN dnf install -y \
      bzip2 \
      ca-certificates \
      curl \
      gzip \
      tar && \
    dnf clean all

RUN case "${TARGETARCH}" in \
      amd64) MINIFORGE_ARCH=x86_64; MINIFORGE_SHA256=848194851a98903134187fbb4ab50efe87b003e0c0f808f97644b7524a62bf2c ;; \
      arm64) MINIFORGE_ARCH=aarch64; MINIFORGE_SHA256=2c113a69297e612b01ca0f320c22a3107a11f2ab9b573d79ac868a175945ce29 ;; \
      *) echo "unsupported architecture: ${TARGETARCH}" >&2; exit 1 ;; \
    esac && \
    curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o /tmp/miniforge.sh \
      "https://github.com/conda-forge/miniforge/releases/download/${MINIFORGE_VERSION}/Miniforge3-${MINIFORGE_VERSION}-Linux-${MINIFORGE_ARCH}.sh" && \
    echo "${MINIFORGE_SHA256}  /tmp/miniforge.sh" | sha256sum -c - && \
    bash /tmp/miniforge.sh -b -p /opt/miniforge && \
    rm -f /tmp/miniforge.sh && \
    /opt/miniforge/bin/conda create -y -p /opt/psi4 \
      --override-channels -c conda-forge \
      psi4=${VERSION} python=3.12 && \
    /opt/miniforge/bin/conda clean -afy

FROM ${BASE}

RUN dnf install -y \
      ca-certificates \
      libgomp && \
    dnf clean all

COPY --from=builder /opt/psi4 /opt/psi4

ENV PATH=/opt/psi4/bin:${PATH} \
    PSI_SCRATCH=/tmp/psi4

RUN mkdir -p /tmp/psi4 && chmod 1777 /tmp/psi4

WORKDIR /workspace
USER root
CMD ["bash"]
