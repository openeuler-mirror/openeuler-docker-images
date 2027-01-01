FROM quay.io/ascend/torch-npu:2.9.0.post8-cann9.1.0-910b-openeuler24.03-py3.12 AS builder
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ENV PIP_INDEX_URL=https://pypi.org/simple

ARG VERSION=0.6.0

RUN export TORCH_DEVICE_BACKEND_AUTOLOAD=0 && \
    python3 -m pip install --no-cache-dir ninja packaging wheel "setuptools>=77.0.3,<81.0.0" "setuptools_scm>=8" grpcio==1.78.0 grpcio-tools==1.78.0 && \
    python3 -m pip download --no-deps --no-build-isolation --no-binary :all: lmcache==${VERSION} -d /tmp/lmcache-src && \
    BUILD_WITH_ASCEND=1 SOC_VERSION=Ascend910B3 ENABLE_CXX11_ABI=1 \
    ASCEND_HOME_PATH=/usr/local/Ascend/ascend-toolkit/latest \
    SETUPTOOLS_SCM_PRETEND_VERSION=${VERSION} \
    python3 -m pip install --no-cache-dir --no-build-isolation /tmp/lmcache-src/lmcache-${VERSION}.tar.gz && \
    rm -rf /tmp/lmcache-src && \
    python3 -m pip cache purge

FROM openeuler/openeuler:24.03-lts-sp5
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ENV PATH=/usr/local/python3.12.13/bin:/usr/local/Ascend/cann-9.1.0/bin:/usr/local/Ascend/cann-9.1.0/tools/ccec_compiler/bin:/usr/local/Ascend/cann-9.1.0/tools/profiler/bin:/usr/local/Ascend/cann-9.1.0/tools/ascend_system_advisor/asys:/usr/local/Ascend/nnal/atb/latest/atb/cxx_abi_1/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin \
    PYTHONPATH=/usr/local/Ascend/ascend-toolkit/latest/python/site-packages:/usr/local/Ascend/ascend-toolkit/latest/opp/built-in/op_impl/ai_core/tbe:/usr/local/Ascend/cann-9.1.0/python/site-packages:/usr/local/Ascend/cann-9.1.0/opp/built-in/op_impl/ai_core/tbe \
    ASCEND_TOOLKIT_HOME=/usr/local/Ascend/cann-9.1.0 \
    ASCEND_TOOLKIT_LATEST_HOME=/usr/local/Ascend/ascend-toolkit/latest \
    ASCEND_AICPU_PATH=/usr/local/Ascend/cann-9.1.0 \
    ASCEND_OPP_PATH=/usr/local/Ascend/cann-9.1.0/opp \
    TOOLCHAIN_HOME=/usr/local/Ascend/cann-9.1.0/toolkit \
    ASCEND_HOME_PATH=/usr/local/Ascend/cann-9.1.0 \
    CMAKE_PREFIX_PATH=/usr/local/Ascend/cann-9.1.0/toolkit/tools/tikicpulib/lib/cmake:/usr/local/Ascend/cann-9.1.0/lib64/cmake \
    LD_LIBRARY_PATH=/usr/local/Ascend/cann-9.1.0/lib64:/usr/local/Ascend/cann-9.1.0/lib64/plugin/opskernel:/usr/local/Ascend/cann-9.1.0/lib64/plugin/nnengine:/usr/local/Ascend/cann-9.1.0/opp/built-in/op_impl/ai_core/tbe/op_tiling:/usr/local/Ascend/driver/lib64:/usr/local/Ascend/driver/lib64/common:/usr/local/Ascend/driver/lib64/driver:/usr/local/Ascend/nnal/atb/latest/atb/cxx_abi_1/lib:/usr/local/Ascend/nnal/atb/latest/atb/cxx_abi_1/examples:/usr/local/Ascend/nnal/atb/latest/atb/cxx_abi_1/tests/atbopstest:/usr/local/Ascend/ascend-toolkit/latest/tools/aml/lib64:/usr/local/Ascend/ascend-toolkit/latest/tools/aml/lib64/plugin:/usr/local/Ascend/ascend-toolkit/latest/lib64:/usr/local/Ascend/ascend-toolkit/latest/lib64/plugin/opskernel:/usr/local/Ascend/ascend-toolkit/latest/lib64/plugin/nnengine:/usr/local/Ascend/ascend-toolkit/latest/opp/built-in/op_impl/ai_core/tbe/op_tiling:/usr/local/Ascend/cann-9.1.0/devlib \
    ATB_HOME_PATH=/usr/local/Ascend/nnal/atb/latest/atb/cxx_abi_1 \
    ATB_CXX_ABI=1

LABEL author="openEuler CloudNative SIG" description="LMCache with Ascend NPU support (torch_npu + CANN)"

RUN dnf install -y \
      numactl-libs \
    && dnf clean all

COPY --from=builder /usr/local/python3.12.13 /usr/local/python3.12.13
COPY --from=builder /usr/local/Ascend /usr/local/Ascend
COPY --from=builder /etc/Ascend /etc/Ascend

USER root

CMD ["/bin/bash"]
