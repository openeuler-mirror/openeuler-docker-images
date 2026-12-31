FROM openeuler/openeuler:24.03-lts-sp5 AS oe-release

FROM quay.io/ascend/vllm-ascend:v0.23.0-openeuler AS builder

ARG VERSION=0.5.9

ENV PIP_INDEX_URL=https://pypi.org/simple \
    PIP_NO_CACHE_DIR=1 \
    SOC_VERSION=Ascend910B3 \
    LMCACHE_TRACK_USAGE=false \
    BUILD_WITH_ASCEND=1 \
    NO_GPU_EXT=1 \
    ENABLE_CXX11_ABI=1 \
    PATH=/opt/lmcache/bin:${PATH} \
    PYTHONPATH=/opt/lmcache/lib/python3.12/site-packages:${PYTHONPATH}

RUN dnf install -y \
      git cmake make \
      gcc gcc-c++ \
      python3-devel python3-pip && \
    dnf clean all

RUN python3 -m pip install --no-cache-dir --prefix=/opt/lmcache \
      --retries 3 --timeout 30 \
      ninja packaging wheel \
      "setuptools>=77.0.3,<81.0.0" "setuptools_scm>=8" \
      grpcio==1.78.0 grpcio-tools==1.78.0 \
      pybind11

RUN export TORCH_DEVICE_BACKEND_AUTOLOAD=0 && \
    python3 -m pip download --no-deps --no-build-isolation --no-binary :all: \
      --dest /tmp/lmcache-src --retries 3 --timeout 30 \
      lmcache==0.5.6 && \
    BUILD_WITH_ASCEND=1 NO_GPU_EXT=1 ENABLE_CXX11_ABI=1 \
    SETUPTOOLS_SCM_PRETEND_VERSION=0.5.6 \
    python3 -m pip install --no-cache-dir --no-build-isolation \
      --prefix=/opt/lmcache --retries 3 --timeout 30 \
      /tmp/lmcache-src/lmcache-0.5.6.tar.gz && \
    rm -rf /tmp/lmcache-src

RUN for i in 1 2 3; do \
      git -c http.version=HTTP/1.1 -c http.postBuffer=524288000 \
        -c http.lowSpeedLimit=1000 -c http.lowSpeedTime=30 \
        clone --depth 1 --branch v${VERSION} \
        --recurse-submodules --shallow-submodules \
        https://github.com/LMCache/LMCache-Ascend.git /tmp/LMCache-Ascend && break; \
      rm -rf /tmp/LMCache-Ascend; \
      sleep 5; \
    done && \
    test -d /tmp/LMCache-Ascend/third_party/hcomm && \
    cd /tmp/LMCache-Ascend && \
    export CPLUS_INCLUDE_PATH=/usr/include/c++/12:/usr/include/c++/12/$(uname -m)-openEuler-linux:${ASCEND_HOME_PATH}/$(uname -m)-linux/pkg_inc:${CPLUS_INCLUDE_PATH} && \
    export LD_LIBRARY_PATH=${LD_LIBRARY_PATH}:${ASCEND_HOME_PATH}/$(uname -m)-linux/devlib && \
    SETUPTOOLS_SCM_PRETEND_VERSION=${VERSION} \
    python3 -m pip install --no-cache-dir --no-build-isolation \
      --prefix=/opt/lmcache --retries 3 --timeout 30 . && \
    cd /tmp && \
    rm -rf /tmp/LMCache-Ascend

FROM quay.io/ascend/vllm-ascend:v0.23.0-openeuler

COPY --from=oe-release /etc/os-release /etc/os-release
COPY --from=oe-release /etc/openEuler-release /etc/openEuler-release
COPY --from=oe-release /etc/system-release-cpe /etc/system-release-cpe

RUN ln -s ${ASCEND_HOME_PATH}/$(uname -m)-linux/devlib /opt/ascend-devlib

ENV LD_LIBRARY_PATH=${LD_LIBRARY_PATH}:/opt/ascend-devlib \
    LMCACHE_TRACK_USAGE=false \
    PATH=/opt/lmcache/bin:${PATH} \
    PYTHONPATH=/opt/lmcache/lib/python3.12/site-packages:${PYTHONPATH}

LABEL author="openEuler CloudNative SIG" description="LMCache-Ascend plugin for running LMCache on Ascend NPU (vLLM-Ascend + CANN)"

COPY --from=builder /opt/lmcache /opt/lmcache

USER root

CMD ["/bin/bash"]
