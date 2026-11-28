ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=v1.3.0

RUN dnf install -y \
      gcc gcc-c++ make findutils \
      curl wget \
      openssl-devel bzip2-devel libffi-devel zlib-devel \
      readline-devel sqlite-devel \
      openmpi-devel openmpi && \
    dnf clean all

RUN curl -fSL -o /tmp/Python-3.12.6.tgz https://www.python.org/ftp/python/3.12.6/Python-3.12.6.tgz && \
    tar -zxf /tmp/Python-3.12.6.tgz -C /tmp && \
    cd /tmp/Python-3.12.6 && \
    ./configure --prefix=/usr/local/python3.12 --enable-shared && \
    make -j$(nproc) && \
    make altinstall && \
    cd / && rm -rf /tmp/Python-3.12.6 /tmp/Python-3.12.6.tgz

RUN echo /usr/local/python3.12/lib > /etc/ld.so.conf.d/python3.12.conf && ldconfig

RUN ln -sf /usr/local/python3.12/bin/python3.12 /usr/local/bin/python3 && \
    ln -sf /usr/local/python3.12/bin/pip3.12 /usr/local/bin/pip3

RUN pip3 install --no-cache-dir --index-url https://download.pytorch.org/whl/cu130 torch==2.9.1

RUN pip3 install --no-cache-dir -i https://pypi.tuna.tsinghua.edu.cn/simple cuda-toolkit==13.1.0

RUN if [ "$(uname -m)" = "aarch64" ]; then \
      dnf install -y gcc-toolset-14-libstdc++ gcc-toolset-14-libgcc && \
      printf '/opt/openEuler/gcc-toolset-14/root/usr/lib64\n' > /etc/ld.so.conf.d/gcc-toolset-14.conf && \
      ldconfig && \
      dnf clean all; \
    fi

RUN if [ "$(uname -m)" = "aarch64" ]; then \
      curl -fSL -o /tmp/tensorrt_llm-${VERSION#v}-cp312-cp312-manylinux_2_39_aarch64.whl \
        "https://pypi.nvidia.com/tensorrt-llm/tensorrt_llm-${VERSION#v}-cp312-cp312-manylinux_2_39_aarch64.whl" && \
      mv /tmp/tensorrt_llm-${VERSION#v}-cp312-cp312-manylinux_2_39_aarch64.whl \
        /tmp/tensorrt_llm-${VERSION#v}-cp312-cp312-manylinux_2_38_aarch64.whl && \
      pip3 install --no-cache-dir --extra-index-url https://pypi.nvidia.com/ \
        /tmp/tensorrt_llm-${VERSION#v}-cp312-cp312-manylinux_2_38_aarch64.whl && \
      rm -f /tmp/tensorrt_llm-*.whl; \
    else \
      pip3 install --no-cache-dir --extra-index-url https://pypi.nvidia.com/ tensorrt_llm==${VERSION#v}; \
    fi

CMD ["/bin/bash"]
