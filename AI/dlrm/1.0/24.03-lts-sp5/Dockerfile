FROM openeuler/openeuler:24.03-lts-sp5 AS builder

RUN python3 -m venv /opt/venv && \
    /opt/venv/bin/pip config set global.extra-index-url https://pypi.tuna.tsinghua.edu.cn/simple && \
    /opt/venv/bin/pip install --no-cache-dir \
      --index-url https://download.pytorch.org/whl/cpu \
      --extra-index-url https://pypi.org/simple \
      torch==2.7.1+cpu && \
    /opt/venv/bin/pip install --no-cache-dir \
      --index-url https://pypi.org/simple \
      future==1.0.0 numpy==1.26.4 onnx==1.17.0 pydot==3.0.3 \
      torchviz==0.0.2 scikit-learn==1.5.2 tqdm==4.67.1 \
      tensorboard==2.18.0 pandas==2.2.3 pyyaml==6.0.2 scipy==1.14.1

RUN curl -fSL --connect-timeout 30 --retry 3 \
      https://gitee.com/ls39938477/dlrm/repository/archive/75d71c81e577bbc63010ff1f0facf00492fdd8f2.tar.gz \
      -o /tmp/dlrm.tar.gz && \
    mkdir -p /opt/dlrm && \
    tar -xzf /tmp/dlrm.tar.gz -C /opt/dlrm --strip-components=1 && \
    rm -f /tmp/dlrm.tar.gz && \
    curl -fSL --connect-timeout 30 --retry 3 \
      https://gitee.com/ls39938477/logging/repository/archive/c7b23b3d7aa1055c60e6513edebd138e1a597c97.tar.gz \
      -o /tmp/logging.tar.gz && \
    mkdir -p /opt/mlperf-logging && \
    tar -xzf /tmp/logging.tar.gz -C /opt/mlperf-logging --strip-components=1 && \
    rm -f /tmp/logging.tar.gz && \
    /opt/venv/bin/pip install --no-cache-dir --no-deps -e /opt/mlperf-logging

FROM openeuler/openeuler:24.03-lts-sp5

RUN dnf install -y \
      python3 python3-pip && \
    dnf clean all

COPY --from=builder /opt/venv /opt/venv
COPY --from=builder /opt/dlrm /opt/dlrm
COPY --from=builder /opt/mlperf-logging /opt/mlperf-logging

ENV PATH=/opt/venv/bin:$PATH
WORKDIR /opt/dlrm
