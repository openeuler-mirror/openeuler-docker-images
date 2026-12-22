ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=0.45.1
ARG TARGETARCH

RUN dnf install -y curl ca-certificates && \
    dnf clean all

RUN ARCH="${TARGETARCH:-$(uname -m)}"; \
    case "$ARCH" in \
      amd64|x86_64) ASSET=agent-browser-linux-x64 ;; \
      arm64|aarch64) ASSET=agent-browser-linux-arm64 ;; \
      *) echo "Unsupported architecture: $ARCH" && exit 1 ;; \
    esac; \
    curl -fSL --connect-timeout 30 --retry 3 \
      "https://github.com/vercel-labs/agent-browser/releases/download/v${VERSION}/${ASSET}" \
      -o /tmp/agent-browser && \
    chmod +x /tmp/agent-browser && \
    /tmp/agent-browser --version

FROM ${BASE}

ARG VERSION=0.45.1

RUN dnf install -y \
      nss nspr atk at-spi2-atk cups-libs libdrm \
      libXcomposite libXdamage libXrandr libXext libXfixes libXi libXcursor \
      libX11 libxcb libxkbcommon libxshmfence \
      mesa-libgbm alsa-lib gtk3 cairo-gobject pango dbus-libs \
      google-noto-cjk-fonts google-noto-emoji-fonts liberation-fonts \
      ca-certificates && \
    dnf clean all

COPY --from=builder /tmp/agent-browser /usr/local/bin/agent-browser

RUN agent-browser install

WORKDIR /workspace

USER root

ENTRYPOINT ["agent-browser"]
CMD ["--help"]
