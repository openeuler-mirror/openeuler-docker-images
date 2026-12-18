ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=162.0.8224.1
ARG TARGETARCH

RUN dnf install -y \
      curl unzip \
    && dnf clean all

WORKDIR /opt/chromium-build

RUN set -eu; \
    arch="${TARGETARCH:-$(uname -m)}"; \
    case "$arch" in \
      amd64|x86_64) \
        pkg="linux64"; \
        sha256="718ec51ac796c5c030d7396fc506bef9897070195848adcf721add6ce3a75c85" ;; \
      arm64|aarch64) \
        pkg="linux-arm64"; \
        sha256="5af676b0d995f5267f92d9b8e7d3f4fd40536ea0d60332ce47d11efe47bab762" ;; \
      *) \
        echo "Unsupported architecture: ${arch}" >&2; \
        exit 1 ;; \
    esac; \
    curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o chrome.zip \
      "https://storage.googleapis.com/chrome-for-testing-public/162.0.8224.0/${pkg}/chrome-${pkg}.zip"; \
    echo "${sha256}  chrome.zip" | sha256sum -c -; \
    mkdir -p /opt/chromium; \
    unzip -q chrome.zip -d /opt/chromium; \
    rm -f chrome.zip; \
    ln -s "/opt/chromium/chrome-${pkg}" /opt/chromium/current; \
    chmod 4755 "/opt/chromium/chrome-${pkg}/chrome_sandbox"

FROM ${BASE}

RUN dnf install -y \
      ca-certificates liberation-fonts dejavu-fonts \
      glibc glib2 atk at-spi2-atk gtk3 pango cairo \
      alsa-lib cups-libs dbus-libs expat systemd-libs \
      nspr nss libcurl \
      libX11 libxcb libXcomposite libXdamage libXext libXfixes libXrandr \
      libXcursor libXi libXrender libXtst libXScrnSaver libxkbcommon \
      mesa-libgbm mesa-libGL libdrm libxshmfence vulkan-loader \
      wget xdg-utils \
    && dnf clean all

COPY --from=builder /opt/chromium/ /opt/chromium/

RUN ln -s /opt/chromium/current/chrome /usr/local/bin/chromium

WORKDIR /workspace

USER root

CMD ["chromium", "--version"]
