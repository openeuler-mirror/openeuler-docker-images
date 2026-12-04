FROM quay.io/ascend/cann:9.1.0-910b-openeuler24.03-py3.12
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

# Harden git against the flaky CI network (HTTP/2 resets, stalled transfers).
ENV GIT_CONFIG_COUNT=4 \
    GIT_CONFIG_KEY_0=http.version \
    GIT_CONFIG_VALUE_0=HTTP/1.1 \
    GIT_CONFIG_KEY_1=http.postBuffer \
    GIT_CONFIG_VALUE_1=524288000 \
    GIT_CONFIG_KEY_2=http.lowSpeedLimit \
    GIT_CONFIG_VALUE_2=1000 \
    GIT_CONFIG_KEY_3=http.lowSpeedTime \
    GIT_CONFIG_VALUE_3=60

ARG VERSION=1.1.1

LABEL author="openEuler CloudNative SIG" description="llama.cpp with Ascend NPU support (CANN backend)"

# Build llama.cpp with the GGML CANN backend (see docs/backend/CANN.md upstream).
# SOC_TYPE is pinned to ascend910b because no NPU is visible during the image build.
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

ENV LD_LIBRARY_PATH=/usr/local/lib64:/usr/local/lib:${LD_LIBRARY_PATH}

CMD ["/bin/bash"]
