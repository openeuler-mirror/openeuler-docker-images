ARG BASE=openeuler/openeuler:24.03-lts-sp5
ARG VERSION=2.11.1
ARG TORCH_VERSION=2.11.0
ARG NUMPY_VERSION=1.26.4

FROM ${BASE} AS builder

ARG VERSION
ARG TORCH_VERSION
ARG NUMPY_VERSION

RUN dnf install -y python3-pip && \
    dnf clean all

RUN pip download --no-cache-dir \
        --index-url https://download.pytorch.org/whl/cpu \
        --extra-index-url https://pypi.tuna.tsinghua.edu.cn/simple \
        --timeout 60 --retries 3 \
        --dest /wheels \
        torch==${TORCH_VERSION} \
        torchaudio==${VERSION} \
        numpy==${NUMPY_VERSION}

FROM ${BASE}

ARG VERSION
ARG TORCH_VERSION
ARG NUMPY_VERSION

RUN dnf install -y python3-pip && \
    dnf clean all

COPY --from=builder /wheels /wheels

RUN pip install --no-cache-dir \
        --no-index \
        --find-links=/wheels \
        torch==${TORCH_VERSION} \
        torchaudio==${VERSION} \
        numpy==${NUMPY_VERSION} && \
    rm -rf /wheels

USER root
