FROM openeuler/openeuler:24.03-lts-sp4 AS builder

ARG VERSION=0.23.3

RUN dnf install -y python3-pip && \
    dnf clean all

RUN pip3 install --no-cache-dir \
      --timeout 60 \
      --retries 3 \
      -i https://pypi.org/simple \
      --target /opt/python-packages \
      "tokenizers==${VERSION}"

FROM openeuler/openeuler:24.03-lts-sp4

ENV PYTHONPATH=/opt/python-packages

COPY --from=builder /opt/python-packages /opt/python-packages

USER root

CMD ["python3"]
