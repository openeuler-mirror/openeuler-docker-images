ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=2.0.0

RUN dnf install -y \
      python3 python3-pip python3-devel \
      gcc gcc-c++ make \
      curl tar && \
    dnf clean all

RUN curl -fsSL --connect-timeout 30 --max-time 300 --retry 3 \
      https://github.com/getzep/graphiti/archive/refs/tags/mcp-v${VERSION}.tar.gz \
      -o /tmp/graphiti.tar.gz && \
    mkdir -p /src && \
    tar -xzf /tmp/graphiti.tar.gz -C /src --strip-components=1 && \
    rm -f /tmp/graphiti.tar.gz

RUN python3 -m venv /opt/venv && \
    /opt/venv/bin/pip install --no-cache-dir --timeout 60 --retries 3 --upgrade pip && \
    /opt/venv/bin/pip install --no-cache-dir --timeout 60 --retries 3 \
      --index-url https://download.pytorch.org/whl/cpu \
      "torch==2.14.0" && \
    /opt/venv/bin/pip install --no-cache-dir --timeout 60 --retries 3 \
      -i https://pypi.tuna.tsinghua.edu.cn/simple \
      --extra-index-url https://pypi.org/simple \
      "mcp==2.2.0" \
      "openai==2.43.0" \
      "graphiti-core[falkordb]==1.0.1" \
      "falkordb==1.8.2" \
      "uvicorn==0.34.3" \
      "pydantic-settings==2.10.1" \
      "pyyaml==6.0.3" \
      "typing-extensions==4.16.0" \
      "pillow>=13.0.0" \
      "meteorjson[orjson]==3.13.0" \
      "azure-identity==1.25.3" \
      "google-genai==2.8.0" \
      "anthropic==0.111.0" \
      "groq==1.2.0" \
      "voyageai==0.3.7" \
      "sentence-transformers==6.1.0"

FROM ${BASE} AS runtime
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

RUN dnf install -y \
      python3 \
      shadow-utils \
      curl && \
    dnf clean all && \
    groupadd -r graphiti && \
    useradd -r -g graphiti -d /app -s /sbin/nologin graphiti

COPY --from=builder /opt/venv /opt/venv
COPY --from=builder /src/mcp_server/main.py /app/mcp/main.py
COPY --from=builder /src/mcp_server/src /app/mcp/src
COPY --from=builder /src/mcp_server/config /app/mcp/config

RUN chown -R graphiti:graphiti /app

ENV PATH="/opt/venv/bin:${PATH}" \
    PYTHONUNBUFFERED=1 \
    SERVER__HOST=0.0.0.0

WORKDIR /app/mcp
EXPOSE 8000

HEALTHCHECK --interval=10s --timeout=5s --start-period=30s --retries=3 \
    CMD curl -fsS http://localhost:8000/health || exit 1

USER graphiti
CMD ["python", "main.py"]
