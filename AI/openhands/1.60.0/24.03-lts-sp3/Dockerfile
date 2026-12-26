ARG BASE=openeuler/openeuler:24.03-lts-sp3

FROM ${BASE} AS source
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=1.60.0

RUN dnf install -y \
      curl tar gzip ca-certificates \
      && dnf clean all

RUN curl -fSL --connect-timeout 30 --retry 5 --retry-delay 5 \
      -o /tmp/openhands.tar.gz \
      "https://github.com/OpenHands/openhands/archive/refs/tags/v${VERSION}.tar.gz" && \
    mkdir -p /src && \
    tar -xzf /tmp/openhands.tar.gz -C /src --strip-components=1 && \
    rm -f /tmp/openhands.tar.gz

FROM ${BASE} AS frontend-build
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=1.60.0
ARG TARGETARCH
ARG NODE_VERSION=24.22.1
ARG NODE_SHA256_X64=6c172a9ab6718f7b801fb5a7bd486af2ee5e32758086a04b84fcce2aa77095e6
ARG NODE_SHA256_ARM64=dbabf7a1cbf947e6059ffad2c27b80041db97dea1e553b62afdee7f13fca336e

RUN dnf install -y \
      curl tar xz ca-certificates \
      && dnf clean all

RUN ARCH="${TARGETARCH:-$(uname -m)}"; \
    case "$ARCH" in \
      amd64|x86_64) NODE_ARCH=x64; NODE_SHA256="${NODE_SHA256_X64}" ;; \
      arm64|aarch64) NODE_ARCH=arm64; NODE_SHA256="${NODE_SHA256_ARM64}" ;; \
      *) echo "Unsupported architecture: $ARCH" >&2; exit 1 ;; \
    esac; \
    curl -fSL --connect-timeout 30 --retry 5 --retry-delay 5 \
      -o /tmp/node.tar.xz \
      "https://nodejs.org/dist/v${NODE_VERSION}/node-v${NODE_VERSION}-linux-${NODE_ARCH}.tar.xz"; \
    echo "${NODE_SHA256}  /tmp/node.tar.xz" | sha256sum -c -; \
    mkdir -p /usr/local/node && \
    tar -xJf /tmp/node.tar.xz -C /usr/local/node --strip-components=1 && \
    rm -f /tmp/node.tar.xz && \
    ln -sf /usr/local/node/bin/node /usr/local/bin/node && \
    ln -sf /usr/local/node/bin/npm /usr/local/bin/npm && \
    ln -sf /usr/local/node/bin/npx /usr/local/bin/npx && \
    node --version && \
    npm --version

COPY --from=source /src /build

WORKDIR /build

ARG VITE_POSTHOG_API_KEY=""
ARG VITE_POSTHOG_SURVEY_ID=""
ARG VITE_BASE_PATH="/canvas"
ARG VITE_WORKING_DIR="/home/openhands/.openhands/agent-canvas/workspaces"

ENV VITE_POSTHOG_API_KEY=${VITE_POSTHOG_API_KEY}
ENV VITE_POSTHOG_SURVEY_ID=${VITE_POSTHOG_SURVEY_ID}
ENV VITE_BASE_PATH=${VITE_BASE_PATH}
ENV VITE_WORKING_DIR=${VITE_WORKING_DIR}

RUN npm config set registry https://registry.npmmirror.com && \
    HUSKY=0 npm ci && \
    npm run build

RUN node -e " \
      const c = JSON.parse(require('fs').readFileSync('/build/config/defaults.json','utf-8')); \
      const lines = [ \
        'CONFIG_AGENT_SERVER_PORT=' + c.ports.agentServer, \
        'CONFIG_AUTOMATION_PORT=' + c.ports.automation, \
        'CONFIG_PROXY_PORT=' + c.ports.proxy, \
        'CONFIG_VSCODE_PORT=' + c.ports.vscode, \
        'CONFIG_STATE_SUBDIR=' + c.paths.stateSubdir, \
        'CONFIG_CONVERSATIONS=' + c.paths.conversations, \
        'CONFIG_BASH_EVENTS=' + c.paths.bashEvents, \
        'CONFIG_AUTOMATION_DB=' + c.paths.automationDb, \
        'CONFIG_CANVAS_BASE_PATH=' + c.paths.canvasBasePath, \
        'CONFIG_VSCODE_BASE_PATH=' + c.paths.vscodeBasePath, \
        'CONFIG_POSTHOG_API_KEY=' + c.telemetry.posthogApiKey, \
        'CONFIG_POSTHOG_HOST=' + c.telemetry.posthogHost \
      ]; \
      require('fs').writeFileSync('/tmp/defaults.env', lines.join('\n') + '\n'); \
    "

FROM ${BASE} AS python-build
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG TARGETARCH
ARG PYTHON_VERSION=3.13.18
ARG PYTHON_RELEASE=20261215
ARG PYTHON_SHA256_X86_64=ff74eb4cbfedf13968cb04545b4626bbcd1c05bf976f7dbaa625cb5143ef44b7
ARG PYTHON_SHA256_AARCH64=6ba18019c976442543df14609e3c8d32943a85dff417900cea3fc9290a61748d
ARG AGENT_SERVER_VERSION=1.73.1
ARG AUTOMATION_VERSION=2.4.0

RUN dnf install -y \
      curl tar gzip ca-certificates \
      gcc gcc-c++ make \
      && dnf clean all

RUN ARCH="${TARGETARCH:-$(uname -m)}"; \
    case "$ARCH" in \
      amd64|x86_64) PY_ARCH=x86_64; PY_SHA256="${PYTHON_SHA256_X86_64}" ;; \
      arm64|aarch64) PY_ARCH=aarch64; PY_SHA256="${PYTHON_SHA256_AARCH64}" ;; \
      *) echo "Unsupported architecture: $ARCH" >&2; exit 1 ;; \
    esac; \
    curl -fSL --connect-timeout 30 --retry 5 --retry-delay 5 \
      -o /tmp/python.tar.gz \
      "https://github.com/astral-sh/python-build-standalone/releases/download/${PYTHON_RELEASE}/cpython-${PYTHON_VERSION}%2B${PYTHON_RELEASE}-${PY_ARCH}-unknown-linux-gnu-install_only_stripped.tar.gz"; \
    echo "${PY_SHA256}  /tmp/python.tar.gz" | sha256sum -c -; \
    mkdir -p /opt/python && \
    tar -xzf /tmp/python.tar.gz -C /opt/python --strip-components=1 && \
    rm -f /tmp/python.tar.gz && \
    ln -sf /opt/python/bin/python3 /opt/python/bin/python && \
    ln -sf /opt/python/bin/pip3 /opt/python/bin/pip && \
    /opt/python/bin/python3 --version

COPY --from=source /src/config/python-constraints.txt /tmp/python-constraints.txt

RUN /opt/python/bin/pip3 install --no-cache-dir --timeout 120 --retries 5 \
      -i https://pypi.tuna.tsinghua.edu.cn/simple \
      --extra-index-url https://pypi.org/simple \
      -c /tmp/python-constraints.txt \
      "openhands-automation==${AUTOMATION_VERSION}" \
      "openhands-tools==${AGENT_SERVER_VERSION}" \
      "openhands-agent-server==${AGENT_SERVER_VERSION}" \
      "filelock>=4.2.9" && \
    ln -sf agent-server /opt/python/bin/openhands-agent-server && \
    /opt/python/bin/python3 -c "from importlib.metadata import version; assert version('openhands-agent-server') == '${AGENT_SERVER_VERSION}'"

FROM ${BASE} AS final
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=1.60.0
ARG VITE_BASE_PATH="/canvas"
ARG VITE_POSTHOG_API_KEY=""

LABEL org.opencontainers.image.title="openhands"
LABEL org.opencontainers.image.description="OpenHands Agent Canvas on openEuler"
LABEL org.opencontainers.image.source="https://github.com/OpenHands/openhands"
LABEL org.opencontainers.image.version="${VERSION}"

ENV AGENT_CANVAS_BASE_PATH=${VITE_BASE_PATH}
ENV VITE_POSTHOG_API_KEY=${VITE_POSTHOG_API_KEY}
ENV PATH="/opt/python/bin:/usr/local/node/bin:${PATH}"

RUN dnf install -y \
      ca-certificates curl git \
      shadow-utils dumb-init \
      libstdc++ libgcc \
      && dnf clean all

COPY --from=python-build /opt/python /opt/python
COPY --from=frontend-build /usr/local/node /usr/local/node

RUN ln -sf /opt/python/bin/python3 /usr/local/bin/python3 && \
    ln -sf /opt/python/bin/python3 /usr/local/bin/python && \
    ln -sf /opt/python/bin/pip3 /usr/local/bin/pip3 && \
    ln -sf /opt/python/bin/pip3 /usr/local/bin/pip && \
    ln -sf /usr/local/node/bin/node /usr/local/bin/node && \
    ln -sf /usr/local/node/bin/npm /usr/local/bin/npm && \
    ln -sf /usr/local/node/bin/npx /usr/local/bin/npx

COPY --from=frontend-build /build/build /opt/agent-canvas/frontend
COPY --from=source /src/scripts/ /opt/agent-canvas/
COPY --from=source /src/config/features.json /opt/config/features.json
COPY --from=source /src/tools/ /opt/agent-canvas/tools/
COPY --from=source /src/docker/entrypoint.sh /opt/agent-canvas/entrypoint.sh
COPY --from=frontend-build /build/node_modules/ws /opt/agent-canvas/node_modules/ws
COPY --from=frontend-build /build/node_modules/httpxy /opt/agent-canvas/node_modules/httpxy
COPY --from=frontend-build /build/node_modules/sirv /opt/agent-canvas/node_modules/sirv
COPY --from=frontend-build /build/node_modules/@polka /opt/agent-canvas/node_modules/@polka
COPY --from=frontend-build /build/node_modules/mrmime /opt/agent-canvas/node_modules/mrmime
COPY --from=frontend-build /build/node_modules/totalist /opt/agent-canvas/node_modules/totalist
COPY --from=frontend-build /build/node_modules/@openhands/extensions /opt/agent-canvas/node_modules/@openhands/extensions
COPY --from=frontend-build /tmp/defaults.env /opt/agent-canvas/defaults.env

RUN chmod +x /opt/agent-canvas/entrypoint.sh && \
    groupadd -r openhands && \
    useradd -r -m -d /home/openhands -g openhands -s /bin/bash openhands && \
    mkdir -p /home/openhands/.openhands/agent-canvas/conversations \
             /home/openhands/.openhands/agent-canvas/bash_events \
             /home/openhands/.openhands/agent-canvas/workspaces \
             /home/openhands/.openhands/automation \
             /projects && \
    chmod 755 /home/openhands && \
    chown -R openhands:openhands /home/openhands /projects

USER openhands

VOLUME ["/home/openhands/.openhands", "/projects"]

EXPOSE 8000

HEALTHCHECK --interval=30s --timeout=5s --start-period=120s --retries=3 \
    CMD curl -fsS "http://127.0.0.1:${PORT:-8000}/health" || exit 1

ENTRYPOINT ["dumb-init", "--", "/opt/agent-canvas/entrypoint.sh"]
