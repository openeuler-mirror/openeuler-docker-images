FROM quay.io/ascend/cann:9.1.0-910b-openeuler24.03-py3.12 AS builder

ARG VERSION=1.2.0

ENV GIT_CONFIG_COUNT=4 \
    GIT_CONFIG_KEY_0=http.version \
    GIT_CONFIG_VALUE_0=HTTP/1.1 \
    GIT_CONFIG_KEY_1=http.postBuffer \
    GIT_CONFIG_VALUE_1=524288000 \
    GIT_CONFIG_KEY_2=http.lowSpeedLimit \
    GIT_CONFIG_VALUE_2=1000 \
    GIT_CONFIG_KEY_3=http.lowSpeedTime \
    GIT_CONFIG_VALUE_3=60

RUN source /usr/local/Ascend/ascend-toolkit/set_env.sh && \
    git clone --branch "v${VERSION}" --depth 1 https://github.com/ggml-org/llama.cpp.git /tmp/llama.cpp && \
    cmake -S /tmp/llama.cpp -B /tmp/llama.cpp/build \
        -DGGML_CANN=on \
        -DCMAKE_BUILD_TYPE=Release \
        -DSOC_TYPE=ascend910b \
        -DLLAMA_BUILD_IS_DEV=OFF \
        -DLLAMA_USE_PREBUILT_UI=OFF && \
    cmake --build /tmp/llama.cpp/build --config Release -j"$(nproc)" && \
    cmake --install /tmp/llama.cpp/build && \
    ldconfig && \
    rm -rf /tmp/llama.cpp

FROM openeuler/openeuler:24.03-lts-sp5

ARG VERSION=1.2.0

LABEL author="openEuler CloudNative SIG" description="llama.cpp with Ascend NPU support (CANN backend)"

RUN dnf install -y \
      numactl-libs \
      bzip2-libs && \
    dnf clean all

COPY --from=builder /usr/local /usr/local
COPY --from=builder /etc/Ascend /etc/Ascend

RUN ldconfig

ENV LD_LIBRARY_PATH=/usr/local/lib64:/usr/local/lib:/usr/local/Ascend/cann-9.1.0/lib64:/usr/local/Ascend/cann-9.1.0/lib64/plugin/opskernel:/usr/local/Ascend/cann-9.1.0/lib64/plugin/nnengine:/usr/local/Ascend/cann-9.1.0/opp/built-in/op_impl/ai_core/tbe/op_tiling:/usr/local/Ascend/cann-9.1.0/devlib:/usr/local/Ascend/driver/lib64:/usr/local/Ascend/driver/lib64/common:/usr/local/Ascend/driver/lib64/driver:/usr/local/Ascend/nnal/atb/latest/atb/cxx_abi_1/lib:/usr/local/Ascend/nnal/atb/latest/atb/cxx_abi_1/examples:/usr/local/Ascend/nnal/atb/latest/atb/cxx_abi_1/tests/atbopstest:/usr/local/Ascend/ascend-toolkit/latest/tools/aml/lib64:/usr/local/Ascend/ascend-toolkit/latest/tools/aml/lib64/plugin:/usr/local/Ascend/ascend-toolkit/latest/lib64:/usr/local/Ascend/ascend-toolkit/latest/lib64/plugin/opskernel:/usr/local/Ascend/ascend-toolkit/latest/lib64/plugin/nnengine:/usr/local/Ascend/ascend-toolkit/latest/opp/built-in/op_impl/ai_core/tbe/op_tiling
ENV PATH=/usr/local/Ascend/nnal/atb/latest/atb/cxx_abi_1/bin:/usr/local/Ascend/ascend-toolkit/latest/bin:/usr/local/Ascend/ascend-toolkit/latest/compiler/ccec_compiler/bin:/usr/local/Ascend/ascend-toolkit/latest/tools/ccec_compiler/bin:/usr/local/Ascend/cann-9.1.0/bin:/usr/local/Ascend/cann-9.1.0/tools/ccec_compiler/bin:/usr/local/Ascend/cann-9.1.0/tools/profiler/bin:/usr/local/Ascend/cann-9.1.0/tools/ascend_system_advisor/asys:/usr/local/Ascend/cann-9.1.0/tools/show_kernel_debug_data:/usr/local/Ascend/cann-9.1.0/tools/msobjdump:${PATH}
ENV ASCEND_HOME_PATH=/usr/local/Ascend/cann-9.1.0
ENV ASCEND_TOOLKIT_HOME=/usr/local/Ascend/cann-9.1.0
ENV ASCEND_TOOLKIT_LATEST_HOME=/usr/local/Ascend/ascend-toolkit/latest
ENV ASCEND_OPP_PATH=/usr/local/Ascend/cann-9.1.0/opp
ENV ASCEND_AICPU_PATH=/usr/local/Ascend/cann-9.1.0
ENV TOOLCHAIN_HOME=/usr/local/Ascend/cann-9.1.0/toolkit
ENV ATB_HOME_PATH=/usr/local/Ascend/nnal/atb/latest/atb/cxx_abi_1
ENV CMAKE_PREFIX_PATH=/usr/local/Ascend/cann-9.1.0/lib64/cmake:/usr/local/Ascend/cann-9.1.0/toolkit/tools/tikicpulib/lib/cmake

USER root
CMD ["/bin/bash"]
