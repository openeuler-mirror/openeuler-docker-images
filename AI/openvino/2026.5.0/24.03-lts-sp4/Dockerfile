ARG BASE=openeuler/openeuler:24.03-lts-sp4
ARG VERSION=2026.5.0

FROM ${BASE} AS builder

ARG VERSION

RUN dnf install -y \
      python3-pip && \
    dnf clean all

RUN python3 -m pip install --no-cache-dir --timeout 60 --retries 3 \
      --index-url https://pypi.tuna.tsinghua.edu.cn/simple \
      --extra-index-url https://pypi.org/simple \
      --prefix=/opt/openvino \
      openvino==${VERSION}

FROM ${BASE} AS runtime

COPY --from=builder /opt/openvino /opt/openvino

ENV PYTHONPATH=/opt/openvino/lib64/python3.11/site-packages:/opt/openvino/lib/python3.11/site-packages
ENV PATH=/opt/openvino/bin:${PATH}

WORKDIR /workspace

USER root

CMD ["bash"]
