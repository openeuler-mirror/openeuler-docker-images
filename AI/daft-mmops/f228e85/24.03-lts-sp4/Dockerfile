ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=f228e85
ARG DAFT_VERSION=0.7.26
ARG PYARROW_VERSION=25.0.0

RUN dnf install -y \
      git python3-pip rust cargo && \
    dnf clean all && \
    rm -rf /var/cache/dnf

RUN git clone --no-checkout https://github.com/daft-engine/daft-mmops.git /src && \
    git -C /src checkout --detach ${VERSION}

RUN pip3 wheel --no-cache-dir --wheel-dir /wheels \
      -i https://pypi.org/simple \
      "daft==${DAFT_VERSION}" \
      "pyarrow==${PYARROW_VERSION}" && \
    pip3 wheel --no-cache-dir --no-deps --wheel-dir /wheels /src

FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=f228e85
ARG DAFT_VERSION=0.7.26
ARG PYARROW_VERSION=25.0.0

LABEL author="openEuler CloudNative SIG" description="Multimodal data processing operators for Daft"

RUN dnf install -y \
      python3-pip && \
    dnf clean all && \
    rm -rf /var/cache/dnf

COPY --from=builder /wheels /wheels

RUN pip3 install --no-cache-dir --no-index --find-links=/wheels \
      "daft-mmops" \
      "daft==${DAFT_VERSION}" \
      "pyarrow==${PYARROW_VERSION}" && \
    rm -rf /wheels && \
    unset OTEL_EXPORTER_OTLP_ENDPOINT \
      OTEL_EXPORTER_OTLP_TRACES_ENDPOINT \
      OTEL_EXPORTER_OTLP_METRICS_ENDPOINT \
      OTEL_EXPORTER_OTLP_LOGS_ENDPOINT \
      DAFT_DEV_OTEL_EXPORTER_OTLP_ENDPOINT && \
    python3 -c "import mmops, mmops._pyo3, daft, pyarrow; assert mmops._pyo3.hello('world') == 'hello from mmops pyo3, world'; print('daft', daft.__version__, 'pyarrow', pyarrow.__version__)"

USER root

WORKDIR /workspace

CMD ["python3"]
