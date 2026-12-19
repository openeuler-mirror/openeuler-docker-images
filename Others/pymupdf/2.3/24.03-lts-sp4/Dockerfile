ARG BASE=openeuler/openeuler:24.03-lts-sp4

FROM ${BASE} AS builder

ARG VERSION=2.3

RUN dnf install -y python3-pip && \
    dnf clean all

RUN pip install --no-cache-dir --prefix=/usr/local \
      -i https://pypi.tuna.tsinghua.edu.cn/simple \
      --extra-index-url https://pypi.org/simple \
      pymupdf==${VERSION}

FROM ${BASE}

COPY --from=builder /usr/local /usr/local

ENV PATH=/usr/local/bin:${PATH}

USER root
