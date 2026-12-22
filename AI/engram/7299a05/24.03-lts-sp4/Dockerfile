FROM openeuler/openeuler:24.03-lts-sp4 AS builder

ARG VERSION=7299a05
ARG TORCH_VERSION=2.5.1
ARG TRANSFORMERS_VERSION=4.46.3

RUN dnf install -y \
      python3-pip \
      python3-numpy \
      python3-sympy \
      curl \
      tar && \
    dnf clean all

RUN python3 -m venv --system-site-packages /opt/venv && \
    /opt/venv/bin/pip install --no-cache-dir \
      --timeout 60 --retries 3 \
      -i https://repo.huaweicloud.com/repository/pypi/simple \
      "torch==${TORCH_VERSION}" \
      "transformers==${TRANSFORMERS_VERSION}"

RUN curl -fSL --connect-timeout 30 --max-time 300 --retry 3 \
      -o /tmp/engram.tar.gz \
      "https://github.com/deepseek-ai/Engram/archive/${VERSION}.tar.gz" && \
    mkdir -p /opt/Engram && \
    tar -xzf /tmp/engram.tar.gz -C /opt/Engram --strip-components=1 && \
    rm -f /tmp/engram.tar.gz

FROM openeuler/openeuler:24.03-lts-sp4

LABEL author="openEuler CloudNative SIG" description="Engram conditional memory module demo with PyTorch and Transformers"

RUN dnf install -y \
      python3-numpy \
      python3-sympy && \
    dnf clean all

COPY --from=builder /opt/venv /opt/venv
COPY --from=builder /opt/Engram /opt/Engram

ENV PATH="/opt/venv/bin:${PATH}"

WORKDIR /opt/Engram

CMD ["/bin/bash"]
