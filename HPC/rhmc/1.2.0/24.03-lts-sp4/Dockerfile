FROM openeuler/openeuler:24.03-lts-sp4
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG TARGETPLATFORM
ARG VERSION=1.2.0
ARG COMMIT=c0a4a199b66347d70208fa63d1576cb0039521c2
ARG CUDA_VERSION=12.8.1
ARG CUDA_BUILD=570.124.06
ARG ARCHITECTURE=80
ARG MAKE_JOBS=8

ENV CUDA_HOME=/usr/local/cuda-12.8
ENV PATH="${CUDA_HOME}/bin:$PATH"

RUN dnf install -y \
        wget git git-lfs make cmake gcc-c++ openmpi-devel bzip2 && \
    git lfs install && \
    dnf clean all

RUN cd /tmp && \
    if [ "${TARGETPLATFORM}" = "linux/arm64" ]; then \
        CUDA_INSTALLER="cuda_${CUDA_VERSION}_${CUDA_BUILD}_linux_sbsa.run"; \
        CUDA_MD5="54ca506e9a2aac0ef9ca2a7640dd107d"; \
    else \
        CUDA_INSTALLER="cuda_${CUDA_VERSION}_${CUDA_BUILD}_linux.run"; \
        CUDA_MD5="e281945bf4ea42788db29457ebc1e6ae"; \
    fi && \
    wget -q "https://developer.download.nvidia.com/compute/cuda/${CUDA_VERSION}/local_installers/${CUDA_INSTALLER}" && \
    echo "${CUDA_MD5}  ${CUDA_INSTALLER}" | md5sum -c - && \
    sh "${CUDA_INSTALLER}" --silent --toolkit && \
    rm -f "${CUDA_INSTALLER}" && \
    ln -sfn "${CUDA_HOME}" /usr/local/cuda

WORKDIR /workspace
RUN git clone https://github.com/LatticeQCD/SIMULATeQCD.git -b v${VERSION} && \
    cd SIMULATeQCD && \
    git checkout -q "${COMMIT}" && \
    sed -i 's|LatticeData() {}|LatticeData() = default;|'                    src/base/indexer/bulkIndexer.h && \
    sed -i 's|__device__ __host__ HaloData() {}|__device__ __host__ HaloData() = default;|' src/base/indexer/haloIndexer.h && \
    sed -i 's|#include "nvToolsExt.h"|#include "nvtx3/nvToolsExt.h"|'        src/base/wrapper/gpu_wrapper.h && \
    sed -i 's|-arch=sm_\${ARCHITECTURE}|--generate-code arch=compute_${ARCHITECTURE},code=sm_${ARCHITECTURE} --generate-code arch=compute_${ARCHITECTURE},code=compute_${ARCHITECTURE}|' CMakeLists.txt

RUN mkdir -p /workspace/buildSIMULATeQCD && \
    cd /workspace/buildSIMULATeQCD && \
    CUDACXX="${CUDA_HOME}/bin/nvcc" cmake ../SIMULATeQCD \
        -DARCHITECTURE="${ARCHITECTURE}" \
        -DCMAKE_CUDA_ARCHITECTURES="${ARCHITECTURE}" \
        -DCMAKE_CUDA_FLAGS="-D__builtin_ia32_prefetch=__builtin_prefetch" \
        -DUSE_GPU_AWARE_MPI=ON \
        -DUSE_GPU_P2P=ON

RUN cd /workspace/buildSIMULATeQCD && \
    make -j "${MAKE_JOBS}" rhmc

WORKDIR /workspace/buildSIMULATeQCD
