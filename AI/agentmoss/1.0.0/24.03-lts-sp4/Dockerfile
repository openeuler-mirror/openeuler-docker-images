FROM openeuler/openeuler:24.03-lts-sp4 AS builder
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=1.0.0
ARG OPENAI_VERSION=3.72.0
ARG HTTPX_VERSION=0.29.0
ARG PYDANTIC_VERSION=2.14.4
ARG TENACITY_VERSION=9.2.1
ARG FASTAPI_VERSION=0.168.1
ARG UVICORN_VERSION=0.58.0
ARG PYYAML_VERSION=6.0.5

RUN dnf install -y \
      python3-pip \
      gcc gcc-c++ make \
      python3-devel libffi-devel openssl-devel \
      tar curl && \
    dnf clean all

WORKDIR /build

RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o agentmoss.tar.gz https://github.com/kunpengcompute/AgentMoss/archive/refs/tags/v${VERSION}.tar.gz && \
    tar -xzf agentmoss.tar.gz --strip-components=1 && \
    rm -f agentmoss.tar.gz

RUN mkdir -p /install/usr && \
    pip3 install --no-cache-dir --root=/install --prefix=/usr \
      --retries 5 --timeout 60 \
      "openai==${OPENAI_VERSION}" \
      "httpx==${HTTPX_VERSION}" \
      "pydantic==${PYDANTIC_VERSION}" \
      "tenacity==${TENACITY_VERSION}" \
      "fastapi==${FASTAPI_VERSION}" \
      "uvicorn[standard]==${UVICORN_VERSION}" \
      "pyyaml==${PYYAML_VERSION}" && \
    pip3 install --no-cache-dir --no-deps --root=/install --prefix=/usr \
      --retries 5 --timeout 60 \
      ./AgentMoss

FROM openeuler/openeuler:24.03-lts-sp4
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=1.0.0

LABEL author="openEuler CloudNative SIG" description="Multi-layer security analysis engine for AI agents"

RUN dnf install -y \
      shadow-utils curl && \
    dnf clean all && \
    groupadd -r agentmoss && \
    useradd -r -m -d /home/agentmoss -g agentmoss agentmoss && \
    mkdir -p /home/agentmoss/.config/agentmoss /home/agentmoss/.agentmoss && \
    chown -R agentmoss:agentmoss /home/agentmoss

COPY --from=builder /install/usr /usr

ENV PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1 \
    AGENT_MOSS_DATA_DIR=/home/agentmoss/.config/agentmoss \
    AGENT_MOSS_STATE_DIR=/home/agentmoss/.agentmoss \
    AGENT_MOSS_DISABLE_LLM=1

WORKDIR /home/agentmoss

USER agentmoss

EXPOSE 9090

VOLUME ["/home/agentmoss/.config/agentmoss", "/home/agentmoss/.agentmoss"]

HEALTHCHECK --interval=30s --timeout=10s --start-period=30s --retries=3 \
    CMD curl -fsS http://127.0.0.1:9090/api/v1/health || exit 1

CMD ["python3", "-m", "agent_moss.cli", "server", "--host", "0.0.0.0", "--port", "9090"]
