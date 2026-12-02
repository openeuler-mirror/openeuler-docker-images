ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=2.15.0

RUN dnf install -y python3-pip && \
    dnf clean all

ARG TARGETARCH
RUN if [ "${TARGETARCH}" = "arm64" ]; then \
        dnf install -y gcc-toolset-14-libstdc++ && \
        cp /opt/openEuler/gcc-toolset-14/root/usr/lib64/libstdc++.so.6.0.33 /lib64/ && \
        ln -sf libstdc++.so.6.0.33 /lib64/libstdc++.so.6 && \
        ldconfig && \
        pip install --no-cache-dir --no-deps \
            --platform manylinux_2_39_aarch64 --python-version 3.11 --abi cp311 \
            --only-binary=:all: --target /usr/lib/python3.11/site-packages \
            "torch-tensorrt==${VERSION}" && \
        pip install --no-cache-dir \
            "torch<2.16.0,>=2.15.0" \
            "tensorrt<11.5.0,>=11.4.0" \
            "packaging>=23" \
            "typing-extensions>=4.7.0" \
            "filelock>=4.2.1" \
            dllist psutil numpy && \
        dnf clean all; \
    else \
        pip install --no-cache-dir "torch-tensorrt==${VERSION}"; \
    fi
