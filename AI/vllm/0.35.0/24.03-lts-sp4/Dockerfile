ARG BASE=openeuler/openeuler:24.03-lts-sp4
ARG VERSION=v0.35.0

FROM ${BASE} AS base
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION

RUN yum install -y \
    ccache \
    git \
    curl \
    wget \
    ca-certificates \
    gcc \
    gcc-c++ \
    python \
    python-pip \
    python3-devel \
    git \
    ffmpeg \
    libSM \
    libXext \
    jq \
    lsof \
    numactl-devel && \
    yum clean all

WORKDIR /workspace

RUN git clone -b ${VERSION} https://github.com/vllm-project/vllm.git

WORKDIR /workspace/vllm

RUN pip install --extra-index https://download.pytorch.org/whl/cpu/ -r requirements/cpu.txt

FROM base AS build 
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

RUN pip install -r requirements/build/cpu.txt

RUN MAX_JOBS=4 VLLM_TARGET_DEVICE=cpu python3 setup.py bdist_wheel 

FROM base AS release
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

COPY --from=build /workspace/vllm/dist /workspace/vllm/dist

RUN pip install dist/*.whl

WORKDIR /workspace

ENTRYPOINT ["python", "-m", "vllm.entrypoints.openai.api_server"]
