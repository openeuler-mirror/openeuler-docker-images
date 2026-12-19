ARG BASE=openeuler/openeuler:24.03-lts-sp4
ARG VERSION=1.57.0
ARG NODE_VERSION=24.22.1
ARG PYTHON_VERSION=3.12.10
ARG AGENT_SERVER_VERSION=1.73.1
ARG AUTOMATION_VERSION=2.1.0

FROM ${BASE} AS source
ARG VERSION
RUN rm -rf /var/cache/dnf /var/cache/yum && \
    dnf clean all && \
    mkdir -p /etc/dnf && \
    (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf) && \
    dnf install -y \
      git ca-certificates curl && \
    dnf clean all
RUN for i in 1 2 3; do \
      git clone --branch v${VERSION} --depth 1 https://github.com/OpenHands/openhands.git /src && break; \
      rm -rf /src; \
      sleep 5; \
    done && \
    test "$(git -C /src rev-parse HEAD)" = "af4f0df1ebeea27be15b126553c084123a3327a6"

FROM ${BASE} AS frontend-build
ARG NODE_VERSION
ARG TARGETARCH
RUN rm -rf /var/cache/dnf /var/cache/yum && \
    dnf clean all && \
    mkdir -p /etc/dnf && \
    (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf) && \
    dnf install -y \
      curl xz tar gzip ca-certificates git && \
    dnf clean all
RUN case "${TARGETARCH}" in \
      amd64) NODE_ARCH=x64; NODE_SHA256=6c172a9ab6718f7b801fb5a7bd486af2ee5e32758086a04b84fcce2aa77095e6 ;; \
      arm64) NODE_ARCH=arm64; NODE_SHA256=dbabf7a1cbf947e6059ffad2c27b80041db97dea1e553b62afdee7f13fca336e ;; \
      *) echo "Unsupported architecture: ${TARGETARCH}" >&2; exit 1 ;; \
    esac && \
    curl -fSL --connect-timeout 30 --retry 3 -o /tmp/node.tar.xz \
      "https://nodejs.org/dist/v${NODE_VERSION}/node-v${NODE_VERSION}-linux-${NODE_ARCH}.tar.xz" && \
    echo "${NODE_SHA256}  /tmp/node.tar.xz" | sha256sum -c - && \
    mkdir -p /usr/local/node && \
    tar -xJf /tmp/node.tar.xz -C /usr/local/node --strip-components=1 && \
    rm -f /tmp/node.tar.xz
ENV PATH=/usr/local/node/bin:$PATH
COPY --from=source /src /build
WORKDIR /build
RUN npm config set fetch-retries 3 && \
    npm config set fetch-retry-mintimeout 20000 && \
    npm config set fetch-retry-maxtimeout 120000 && \
    npm config set fetch-timeout 300000 && \
    npm ci --no-audit --no-fund
ARG VITE_POSTHOG_API_KEY=""
ARG VITE_POSTHOG_SURVEY_ID=""
ARG VITE_BASE_PATH="/canvas"
ARG VITE_WORKING_DIR="/home/openhands/.openhands/agent-canvas/workspaces"
ENV VITE_POSTHOG_API_KEY=${VITE_POSTHOG_API_KEY}
ENV VITE_POSTHOG_SURVEY_ID=${VITE_POSTHOG_SURVEY_ID}
ENV VITE_BASE_PATH=${VITE_BASE_PATH}
ENV VITE_WORKING_DIR=${VITE_WORKING_DIR}
RUN npm run build && \
    node -e "const c=JSON.parse(require('fs').readFileSync('/build/config/defaults.json','utf-8')); const lines=['CONFIG_AGENT_SERVER_PORT='+c.ports.agentServer,'CONFIG_AUTOMATION_PORT='+c.ports.automation,'CONFIG_PROXY_PORT='+c.ports.proxy,'CONFIG_VSCODE_PORT='+c.ports.vscode,'CONFIG_STATE_SUBDIR='+c.paths.stateSubdir,'CONFIG_CONVERSATIONS='+c.paths.conversations,'CONFIG_BASH_EVENTS='+c.paths.bashEvents,'CONFIG_AUTOMATION_DB='+c.paths.automationDb,'CONFIG_CANVAS_BASE_PATH='+c.paths.canvasBasePath,'CONFIG_VSCODE_BASE_PATH='+c.paths.vscodeBasePath,'CONFIG_POSTHOG_API_KEY='+c.telemetry.posthogApiKey,'CONFIG_POSTHOG_HOST='+c.telemetry.posthogHost]; require('fs').writeFileSync('/build/defaults.env', lines.join('\n')+'\n');" && \
    mkdir -p /opt/agent-canvas/frontend /opt/agent-canvas/node_modules/@openhands /opt/config && \
    cp -a /build/build/. /opt/agent-canvas/frontend/ && \
    cp /build/scripts/static-server.mjs /build/scripts/bind-host.mjs /build/scripts/feature-policy.mjs /build/scripts/proxy-utils.mjs /build/scripts/http-body.mjs /build/scripts/mars-web-bridge.mjs /build/scripts/mars-tunnel-bridge.mjs /build/scripts/mars-api.mjs /build/scripts/mars-credentials.mjs /build/scripts/mars-secret-store.mjs /build/scripts/mars-lock-file.mjs /build/scripts/mars-oauth.mjs /build/scripts/mars-session.mjs /build/scripts/mars-guest-front.mjs /build/scripts/tunnel-client.mjs /build/scripts/tunnel-registry.mjs /build/scripts/runtime-services-info.mjs /opt/agent-canvas/ && \
    cp /build/config/features.json /opt/config/features.json && \
    cp -a /build/node_modules/ws /build/node_modules/httpxy /build/node_modules/sirv /build/node_modules/@polka /build/node_modules/mrmime /build/node_modules/totalist /opt/agent-canvas/node_modules/ && \
    cp -a /build/node_modules/@openhands/extensions /opt/agent-canvas/node_modules/@openhands/ && \
    cp -a /build/tools /opt/agent-canvas/tools && \
    cp /build/defaults.env /build/docker/entrypoint.sh /build/package.json /opt/agent-canvas/ && \
    chmod +x /opt/agent-canvas/entrypoint.sh

FROM ${BASE} AS python-build
ARG PYTHON_VERSION
ARG AGENT_SERVER_VERSION
ARG AUTOMATION_VERSION
RUN rm -rf /var/cache/dnf /var/cache/yum && \
    dnf clean all && \
    mkdir -p /etc/dnf && \
    (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf) && \
    dnf install -y \
      gcc gcc-c++ make \
      openssl-devel libffi-devel zlib-devel bzip2-devel \
      sqlite-devel readline-devel ncurses-devel xz-devel gdbm-devel libuuid-devel \
      curl tar gzip xz ca-certificates && \
    dnf clean all
RUN curl -fSL --connect-timeout 30 --retry 3 -o /tmp/Python-${PYTHON_VERSION}.tgz \
      "https://repo.huaweicloud.com/python/${PYTHON_VERSION}/Python-${PYTHON_VERSION}.tgz" && \
    echo "15d9c623abfd2165fe816ea1fb385d6ed8cf3c664661ab357f1782e3036a6dac  /tmp/Python-${PYTHON_VERSION}.tgz" | sha256sum -c - && \
    tar -xzf /tmp/Python-${PYTHON_VERSION}.tgz -C /tmp && \
    cd /tmp/Python-${PYTHON_VERSION} && \
    ./configure --prefix=/usr/local/python${PYTHON_VERSION} --enable-shared LDFLAGS="-Wl,-rpath,/usr/local/python${PYTHON_VERSION}/lib" && \
    make -j"$(nproc)" && \
    make altinstall && \
    rm -rf /tmp/Python-${PYTHON_VERSION} /tmp/Python-${PYTHON_VERSION}.tgz && \
    PY_SHORT="$(echo "${PYTHON_VERSION}" | cut -d. -f1,2)" && \
    ln -sf /usr/local/python${PYTHON_VERSION}/bin/python${PY_SHORT} /usr/local/python${PYTHON_VERSION}/bin/python3 && \
    ln -sf /usr/local/python${PYTHON_VERSION}/bin/python${PY_SHORT} /usr/local/python${PYTHON_VERSION}/bin/python && \
    ln -sf /usr/local/python${PYTHON_VERSION}/bin/pip${PY_SHORT} /usr/local/python${PYTHON_VERSION}/bin/pip3 && \
    ln -sf /usr/local/python${PYTHON_VERSION}/bin/pip${PY_SHORT} /usr/local/python${PYTHON_VERSION}/bin/pip
COPY --from=source /src/config/python-constraints.txt /tmp/python-constraints.txt
ENV PATH=/usr/local/python3.12.10/bin:$PATH
RUN python -m pip install --no-cache-dir --timeout 120 --retries 3 \
      -i https://pypi.tuna.tsinghua.edu.cn/simple \
      --extra-index-url https://pypi.org/simple "pip==26.2.2" && \
    python -m pip install --no-cache-dir --timeout 120 --retries 3 \
      -i https://pypi.tuna.tsinghua.edu.cn/simple \
      --extra-index-url https://pypi.org/simple \
      -c /tmp/python-constraints.txt \
      "openhands-agent-server==${AGENT_SERVER_VERSION}" \
      "openhands-tools==${AGENT_SERVER_VERSION}" \
      "openhands-automation==${AUTOMATION_VERSION}" \
      "openhands-sdk==${AGENT_SERVER_VERSION}" \
      "openhands-workspace==${AGENT_SERVER_VERSION}" \
      "filelock>=4.2.9" && \
    ln -sf /usr/local/python${PYTHON_VERSION}/bin/agent-server /usr/local/python${PYTHON_VERSION}/bin/openhands-agent-server && \
    python -m pip check && \
    rm -rf /root/.cache/pip

FROM ${BASE}
ARG TARGETARCH
RUN rm -rf /var/cache/dnf /var/cache/yum && \
    dnf clean all && \
    mkdir -p /etc/dnf && \
    (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf) && \
    dnf install -y \
      bash ca-certificates curl git tmux shadow \
      findutils grep sed tar gzip xz jq procps-ng util-linux \
      libatomic libffi libuuid openssl-libs zlib readline ncurses-libs xz-libs bzip2 sqlite gdbm tzdata && \
    dnf clean all && \
    case "${TARGETARCH}" in \
      amd64) TINI_ARCH=amd64; TINI_SHA256=c5b0666b4cb676901f90dfcb37106783c5fe2077b04590973b885950611b30ee ;; \
      arm64) TINI_ARCH=arm64; TINI_SHA256=eae1d3aa50c48fb23b8cbdf4e369d0910dfc538566bfd09df89a774aa84a48b9 ;; \
      *) echo "Unsupported architecture: ${TARGETARCH}" >&2; exit 1 ;; \
    esac && \
    curl -fSL --connect-timeout 30 --retry 3 -o /usr/local/bin/tini \
      "https://github.com/krallin/tini/releases/download/v0.19.0/tini-static-${TINI_ARCH}" && \
    echo "${TINI_SHA256}  /usr/local/bin/tini" | sha256sum -c - && \
    chmod 755 /usr/local/bin/tini && \
    tini --version && \
    groupadd -r openhands && \
    useradd -r -g openhands -m -d /home/openhands -s /bin/bash openhands
COPY --from=python-build /usr/local/python3.12.10 /usr/local/python3.12.10
COPY --from=frontend-build /usr/local/node /usr/local/node
COPY --from=frontend-build /opt/agent-canvas /opt/agent-canvas
COPY --from=frontend-build /opt/config/features.json /opt/config/features.json
ENV HOME=/home/openhands \
    PATH=/usr/local/python3.12.10/bin:/usr/local/node/bin:$PATH \
    LANG=C.utf8 \
    LC_ALL=C.utf8 \
    AGENT_CANVAS_BASE_PATH=/canvas
RUN mkdir -p /home/openhands/.openhands/agent-canvas/conversations \
             /home/openhands/.openhands/agent-canvas/bash_events \
             /home/openhands/.openhands/agent-canvas/workspaces \
             /home/openhands/.openhands/automation \
             /projects && \
    chmod 755 /home/openhands && \
    chown -R openhands:openhands /home/openhands/.openhands /projects
WORKDIR /
USER openhands
VOLUME ["/home/openhands/.openhands", "/projects"]
EXPOSE 8000
HEALTHCHECK --interval=30s --timeout=5s --start-period=120s --retries=3 \
  CMD curl -fsS http://127.0.0.1:8000/health >/dev/null && curl -fsS http://127.0.0.1:8000/api/automation/health >/dev/null || exit 1
ENTRYPOINT ["tini", "--", "/opt/agent-canvas/entrypoint.sh"]
