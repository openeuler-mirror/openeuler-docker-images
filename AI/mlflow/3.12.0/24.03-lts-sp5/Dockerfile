ARG BASE=openeuler/openeuler:24.03-lts-sp5

FROM ${BASE}

ARG VERSION=3.12.0

RUN yum install -y \
      python3-pip \
      shadow-utils && \
    yum clean all

RUN pip3 install --no-cache-dir mlflow==${VERSION} -i https://pypi.org/simple && \
    groupadd -r mlflow && \
    useradd -r -g mlflow --shell /bin/bash --create-home mlflow && \
    mkdir -p /mlflow && \
    chown mlflow:mlflow /mlflow

USER mlflow

ENV MLFLOW_TRACKING_URI=/mlflow

EXPOSE 5000

HEALTHCHECK --interval=30s --timeout=5s --start-period=20s --retries=3 \
    CMD curl -fsS http://127.0.0.1:5000/health || exit 1

CMD ["mlflow", "server", "--backend-store-uri", "/mlflow", "--default-artifact-root", "/mlflow", "--host", "0.0.0.0"]
