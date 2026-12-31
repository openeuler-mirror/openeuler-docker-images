ARG BASE=openeuler/openeuler:24.03-lts-sp5
FROM ${BASE}

ARG VERSION=0.3.23

LABEL author="ls" description="langchain"

RUN dnf install -y python3-pip && \
    dnf clean all

RUN pip install --no-cache-dir "langchain==${VERSION}" \
    -i https://mirrors.aliyun.com/pypi/simple/
