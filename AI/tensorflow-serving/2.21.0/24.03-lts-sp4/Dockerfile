ARG BASE_IMAGE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE_IMAGE} AS builder

# TensorFlow Serving is only published as an amd64 prebuilt binary by upstream
# (the apt repository has no arm64 index and tensorflow/serving is a
# single-architecture amd64 image), so the arm64 build is not offered here.
ARG VERSION=2.21.0
ARG TFMS_SHA256=46f35b7b1f8bf4c3e83acbf3be35d144c10986b8f1b993e8f4a6670a9988dcd3

RUN dnf install -y \
      curl \
      ca-certificates \
      binutils \
      tar \
      xz \
      zstd && \
    dnf clean all

RUN set -eux; \
    case "$(uname -m)" in \
      x86_64) ;; \
      *) echo "TensorFlow Serving ${VERSION} only provides an x86_64 binary" >&2; exit 1 ;; \
    esac; \
    url="https://storage.googleapis.com/tensorflow-serving-apt/pool/tensorflow-model-server/t/tensorflow-model-server/tensorflow-model-server_${VERSION}_all.deb"; \
    curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 -o /tmp/tensorflow-model-server.deb "${url}"; \
    echo "${TFMS_SHA256}  /tmp/tensorflow-model-server.deb" | sha256sum -c -; \
    mkdir -p /tmp/tensorflow-model-server; \
    cd /tmp/tensorflow-model-server; \
    ar x /tmp/tensorflow-model-server.deb; \
    tar -xf data.tar* usr/bin/tensorflow_model_server; \
    install -Dm0755 usr/bin/tensorflow_model_server /out/tensorflow_model_server

FROM ${BASE_IMAGE}

ARG VERSION=2.21.0

LABEL org.opencontainers.image.title="TensorFlow Serving" \
      org.opencontainers.image.version="${VERSION}" \
      org.opencontainers.image.licenses="Apache-2.0" \
      org.opencontainers.image.source="https://github.com/tensorflow/serving" \
      author="openEuler CloudNative SIG"

# ca-certificates and curl are kept in the runtime image so the health check and
# ad-hoc REST requests work out of the box.
RUN dnf install -y \
      ca-certificates \
      curl \
      libstdc++ && \
    dnf clean all && \
    mkdir -p /models

COPY --from=builder /out/tensorflow_model_server /usr/local/bin/tensorflow_model_server
COPY entrypoint.sh /usr/local/bin/tf_serving_entrypoint.sh

RUN chmod 0755 \
      /usr/local/bin/tensorflow_model_server \
      /usr/local/bin/tf_serving_entrypoint.sh

ENV MODEL_BASE_PATH=/models \
    MODEL_NAME=model

EXPOSE 8500 8501

# Liveness only: TF Serving opens its ports only after the first servable
# version is loaded, so this turns healthy once a model is mounted under
# ${MODEL_BASE_PATH}/${MODEL_NAME}/<version>.
HEALTHCHECK --interval=30s --timeout=10s --start-period=60s --retries=3 \
    CMD curl -s -o /dev/null --max-time 5 "http://127.0.0.1:8501/v1/models/${MODEL_NAME}" || exit 1

USER root

ENTRYPOINT ["/usr/local/bin/tf_serving_entrypoint.sh"]
