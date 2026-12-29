ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=0.2.0

RUN dnf install -y \
      python3-pip python3-wheel python3-setuptools \
      python3-numpy python3-scipy python3-pandas \
      python3-matplotlib python3-xarray \
      python3-click python3-tqdm python3-tomli \
      python3-attrs python3-cffi python3-jinja2 \
      python3-dateutil python3-packaging && \
    dnf clean all

RUN python3 -m venv --system-site-packages /opt/venv && \
    /opt/venv/bin/pip install --no-cache-dir --no-build-isolation --no-deps \
      --timeout 60 --retries 3 \
      -i https://mirrors.aliyun.com/pypi/simple/ \
      bmi-wavewatch3==${VERSION} \
      bmipy==2.0.1 \
      cfgrib==0.9.15.1 \
      eccodes==2.51.0 \
      findlibs==0.1.5

FROM ${BASE}

ARG VERSION=0.2.0

RUN dnf install -y \
      python3-numpy python3-scipy python3-pandas \
      python3-matplotlib python3-xarray \
      python3-click python3-tqdm python3-tomli \
      python3-attrs python3-cffi python3-jinja2 \
      python3-dateutil python3-packaging && \
    dnf clean all

LABEL author="openEuler CloudNative SIG" description="bmi-wavewatch3 Python package for fetching and working with WAVEWATCH III data"

COPY --from=builder /opt/venv /opt/venv

ENV PATH=/opt/venv/bin:${PATH}

WORKDIR /workspace

USER root

CMD ["/bin/bash"]
