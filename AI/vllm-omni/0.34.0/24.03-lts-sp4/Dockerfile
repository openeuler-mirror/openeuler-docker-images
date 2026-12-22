ARG BASE=openeuler/openeuler:24.03-lts-sp4
ARG VERSION=0.34.0

FROM ${BASE} AS builder

ARG VERSION

ENV LANG=C.UTF-8 \
    PIP_DISABLE_PIP_VERSION_CHECK=1 \
    PIP_NO_CACHE_DIR=1 \
    PATH=/opt/venv/bin:$PATH

RUN dnf install -y \
      gcc gcc-c++ make cmake ninja-build \
      rust cargo perl \
      python3-devel python3-pip \
      numactl-devel openssl-devel libffi-devel \
      git curl wget ca-certificates tar gzip bzip2 xz patch unzip \
      && dnf clean all

RUN python3 -m venv /opt/venv && \
    pip install --no-cache-dir --timeout 60 --retries 5 \
      -i https://pypi.tuna.tsinghua.edu.cn/simple \
      --extra-index-url https://pypi.org/simple \
      "setuptools==78.1.1" "wheel==0.45.1" "setuptools-scm==8.3.1"

WORKDIR /workspace

RUN git clone --depth 1 --branch v${VERSION} https://github.com/vllm-project/vllm.git && \
    git clone --depth 1 --branch v${VERSION} https://github.com/vllm-project/vllm-omni.git

WORKDIR /workspace/vllm

RUN pip install --no-cache-dir --timeout 120 --retries 5 \
      -i https://pypi.tuna.tsinghua.edu.cn/simple \
      --extra-index-url https://pypi.org/simple \
      --extra-index-url https://download.pytorch.org/whl/cpu \
      -r requirements/cpu.txt && \
    pip install --no-cache-dir --timeout 120 --retries 5 \
      -i https://pypi.tuna.tsinghua.edu.cn/simple \
      --extra-index-url https://pypi.org/simple \
      --extra-index-url https://download.pytorch.org/whl/cpu \
      -r requirements/build/cpu.txt

RUN VLLM_TARGET_DEVICE=cpu VLLM_VERSION_OVERRIDE=${VERSION} MAX_JOBS=4 \
      python3 setup.py bdist_wheel && \
    pip install --no-cache-dir --no-deps dist/*.whl

WORKDIR /workspace/vllm-omni

RUN VLLM_OMNI_TARGET_DEVICE=cpu VLLM_OMNI_VERSION_OVERRIDE=${VERSION} \
      pip install --no-cache-dir --no-build-isolation --timeout 120 --retries 5 \
      -i https://pypi.tuna.tsinghua.edu.cn/simple \
      --extra-index-url https://pypi.org/simple \
      --extra-index-url https://download.pytorch.org/whl/cpu \
      .

FROM ${BASE} AS runtime

ARG VERSION

ENV LANG=C.UTF-8 \
    PATH=/opt/venv/bin:$PATH \
    PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1 \
    HF_HOME=/root/.cache/huggingface

RUN dnf install -y \
      ca-certificates curl \
      ffmpeg espeak-ng \
      libSM libXext numactl-libs \
      && dnf clean all

COPY --from=builder /opt/venv /opt/venv

WORKDIR /workspace

USER root

EXPOSE 8091

HEALTHCHECK --interval=30s --timeout=10s --start-period=120s --retries=3 \
    CMD curl -fsS http://127.0.0.1:8091/health || exit 1

CMD ["vllm", "serve", "--help"]
