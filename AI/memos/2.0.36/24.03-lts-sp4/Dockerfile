FROM openeuler/openeuler:24.03-lts-sp4 AS builder

ARG VERSION=2.0.36

RUN dnf install -y \
      python3-pip \
      gcc gcc-c++ make \
      libffi-devel python3-devel \
      tar curl && \
    dnf clean all

WORKDIR /build

RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o memos.tar.gz https://github.com/MemTensor/MemOS/archive/refs/tags/v${VERSION}.tar.gz && \
    tar -xzf memos.tar.gz --strip-components=1 && \
    rm -f memos.tar.gz

RUN mkdir -p /install/usr && \
    pip3 install --no-cache-dir --root=/install --prefix=/usr \
      -i https://pypi.tuna.tsinghua.edu.cn/simple \
      --extra-index-url https://pypi.org/simple \
      --retries 5 --timeout 60 \
      -r docker/requirements.txt

FROM openeuler/openeuler:24.03-lts-sp4

ARG VERSION=2.0.36

LABEL author="openEuler CloudNative SIG" description="MemOS AI memory operating system REST API server"

RUN dnf install -y \
      shadow \
      curl && \
    dnf clean all && \
    groupadd -r memos && \
    useradd -r -g memos memos

ENV PYTHONPATH=/app/src \
    PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    HF_ENDPOINT=https://hf-mirror.com

COPY --from=builder /install/usr /usr
COPY --from=builder /build/src /app/src
COPY --from=builder /build/docker /app/docker

WORKDIR /app

RUN chown -R memos:memos /app

USER memos

EXPOSE 8000

HEALTHCHECK --interval=30s --timeout=10s --start-period=30s --retries=3 \
    CMD curl -fsS http://127.0.0.1:8000/health || exit 1

CMD ["python3", "-m", "uvicorn", "memos.api.server_api:app", "--host", "0.0.0.0", "--port", "8000"]
