ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder
ARG VERSION=1.66.1
ENV PLAYWRIGHT_BROWSERS_PATH=/ms-playwright
RUN dnf install -y \
      nodejs npm \
      ca-certificates \
    && dnf clean all
RUN npm install -g --prefix /usr/local playwright@${VERSION} \
      --no-audit --no-fund \
      --fetch-retries=5 \
      --fetch-retry-mintimeout=20000 \
      --fetch-retry-maxtimeout=120000 \
      --fetch-timeout=300000 && \
    npm cache clean --force
RUN PLATFORM="$(uname -m)" && \
    case "${PLATFORM}" in \
      x86_64) PLATFORM="ubuntu22.04-x64" ;; \
      aarch64) PLATFORM="ubuntu22.04-arm64" ;; \
    esac && \
    PLAYWRIGHT_SKIP_VALIDATE_HOST_REQUIREMENTS=1 \
    PLAYWRIGHT_HOST_PLATFORM_OVERRIDE="${PLATFORM}" \
    PLAYWRIGHT_DOWNLOAD_CONNECTION_TIMEOUT=120000 \
    playwright install chromium firefox webkit

FROM ${BASE}
ENV PLAYWRIGHT_BROWSERS_PATH=/ms-playwright
RUN dnf install -y \
      nodejs npm \
      xorg-x11-server-Xvfb \
      fontconfig freetype \
      google-noto-emoji-fonts liberation-fonts wqy-zenhei-fonts wqy-microhei-fonts thai-scalable-fonts \
      alsa-lib at-spi2-atk atk at-spi2-core cairo cairo-gobject cups-libs \
      dbus-libs dbus-glib libdrm mesa-libgbm glib2 nspr nss pango \
      libX11 libxcb libXcomposite libXdamage libXext libXfixes libXcursor \
      libXi libXrandr libXrender libXtst libxkbcommon wayland \
      gdk-pixbuf2 gtk3 gtk4 \
      ffmpeg-libs x264-libs \
      libicu libatomic enchant2 libepoxy libevent flite \
      libglvnd-gles libglvnd-glx libglvnd-opengl mesa-libEGL mesa-libGL \
      harfbuzz hyphen libjpeg-turbo lcms2 opus libpng libsecret libvpx libwebp \
      libxml2 libxslt \
      gstreamer1 gstreamer1-plugins-base gstreamer1-plugins-bad-free gstreamer1-plugins-good gstreamer1-libav \
      libsoup3 libproxy libgudev libnotify openjpeg2 libevdev libffi \
    && dnf clean all
COPY --from=builder /ms-playwright /ms-playwright
COPY --from=builder /usr/local/lib/node_modules /usr/local/lib/node_modules
RUN ln -s ../lib/node_modules/playwright/cli.js /usr/local/bin/playwright
USER root
CMD ["playwright", "--version"]
