ARG BASE=openeuler/openeuler:24.03-lts-sp5
ARG VERSION=v1.23.0

FROM ${BASE} AS builder

ARG VERSION

ENV PIP_INDEX_URL=https://mirrors.aliyun.com/pypi/simple/

RUN dnf install -y \
      python3 python3-devel python3-pip \
      gcc gcc-c++ make \
      cmake ninja-build \
      git && \
    dnf clean all

WORKDIR /workspace

RUN git clone --depth 1 -b ${VERSION} https://github.com/onnx/onnx.git

WORKDIR /workspace/onnx

RUN pip3 wheel --no-cache-dir --no-deps -w /wheels .

FROM ${BASE}

ENV PIP_INDEX_URL=https://mirrors.aliyun.com/pypi/simple/

RUN dnf install -y \
      python3 python3-pip && \
    dnf clean all

COPY --from=builder /wheels /wheels

RUN pip3 install --no-cache-dir /wheels/onnx-*.whl \
      numpy==2.2.6 \
      protobuf==6.31.1 \
      typing_extensions==4.14.0 \
      ml_dtypes==0.5.4 && \
    rm -rf /wheels

WORKDIR /workspace
