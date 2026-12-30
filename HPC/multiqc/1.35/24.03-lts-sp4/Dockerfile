ARG BASE=openeuler/openeuler:24.03-lts-sp4

FROM ${BASE} AS builder

ARG VERSION=1.35

RUN dnf install -y python3-pip && \
    dnf clean all

RUN python3 -m venv /opt/venv && \
    /opt/venv/bin/pip install --no-cache-dir --timeout 60 --retries 3 \
      -i https://pypi.org/simple \
      multiqc==${VERSION}

FROM ${BASE}

COPY --from=builder /opt/venv /opt/venv

ENV PATH=/opt/venv/bin:$PATH

WORKDIR /data

USER root

CMD ["/bin/bash"]
