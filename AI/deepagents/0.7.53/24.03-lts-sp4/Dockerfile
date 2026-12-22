ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=0.7.53

RUN dnf install -y \
      python3-pip && \
    dnf clean all

RUN pip3 install --no-cache-dir \
      --timeout 60 --retries 3 \
      --target=/opt/deepagents \
      -i https://pypi.tuna.tsinghua.edu.cn/simple \
      --extra-index-url https://pypi.org/simple \
      deepagents==${VERSION}

FROM ${BASE}

ARG VERSION=0.7.53

LABEL author="openEuler CloudNative SIG" description="Deep Agents"

RUN dnf install -y \
      python3 && \
    dnf clean all

COPY --from=builder /opt/deepagents /opt/deepagents
ENV PYTHONPATH=/opt/deepagents

USER root

CMD ["/bin/bash"]
