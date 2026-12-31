ARG BASE=openeuler/openeuler:24.03-lts-sp4

FROM ${BASE} AS builder

ARG VERSION=1.66.0

ENV PLAYWRIGHT_BROWSERS_PATH=/ms-playwright
ENV PLAYWRIGHT_DOWNLOAD_CONNECTION_TIMEOUT=60000

RUN dnf install -y \
      nodejs npm \
    && dnf clean all \
    && rm -rf /var/cache/dnf

RUN npm install -g \
      --fetch-retries=3 \
      --fetch-timeout=60000 \
      playwright@${VERSION} \
    && playwright install chromium firefox \
    && npm cache clean --force

FROM ${BASE}

ARG VERSION=1.66.0

RUN dnf install -y \
      nodejs npm \
      alsa-lib at-spi2-atk at-spi2-core atk cairo cairo-gobject cups-libs dbus-libs \
      glib2 nspr nss pango gdk-pixbuf2 gtk3 \
      libdrm mesa-libgbm libxcb libxkbcommon libxshmfence \
      libX11 libXcomposite libXcursor libXdamage libXext libXfixes libXi libXrandr libXrender libXtst \
      ffmpeg-libs \
      fontconfig freetype liberation-fonts \
    && dnf clean all \
    && rm -rf /var/cache/dnf

COPY --from=builder /usr/local/lib/node_modules/ /usr/local/lib/node_modules/
COPY --from=builder /ms-playwright/ /ms-playwright/

RUN ln -sf /usr/local/lib/node_modules/playwright/cli.js /usr/local/bin/playwright \
    && chmod +x /usr/local/lib/node_modules/playwright/cli.js

ENV PLAYWRIGHT_BROWSERS_PATH=/ms-playwright
ENV NODE_PATH=/usr/local/lib/node_modules

RUN playwright --version | grep -F "${VERSION}"

WORKDIR /workspace

USER root

CMD ["playwright", "--version"]
