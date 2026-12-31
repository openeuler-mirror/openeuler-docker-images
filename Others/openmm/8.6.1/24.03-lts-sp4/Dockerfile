ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=8.6.1

RUN dnf install -y \
      gcc gcc-c++ make cmake \
      swig doxygen \
      python3-devel python3-numpy python3-Cython python3-setuptools \
      curl tar gzip && \
    dnf clean all && rm -rf /var/cache/dnf

WORKDIR /opt/openmm

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o openmm-${VERSION}.tar.gz \
      https://github.com/openmm/openmm/archive/refs/tags/${VERSION}.tar.gz && \
    tar -xzf openmm-${VERSION}.tar.gz -C /opt/openmm --strip-components=1 && \
    rm -f openmm-${VERSION}.tar.gz

RUN cmake -S /opt/openmm -B /opt/openmm-build \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_INSTALL_PREFIX=/usr/local/openmm \
      -DPYTHON_EXECUTABLE=/usr/bin/python3 \
      -DOPENMM_BUILD_CUDA_LIB=OFF \
      -DOPENMM_BUILD_OPENCL_LIB=OFF \
      -DOPENMM_BUILD_HIP_LIB=OFF \
      -DBUILD_TESTING=OFF && \
    cmake --build /opt/openmm-build -j$(nproc) && \
    cmake --build /opt/openmm-build --target install && \
    cmake --build /opt/openmm-build --target PythonInstall && \
    python3 -c "from openmm import Platform; assert Platform.getOpenMMVersion() == '${VERSION}'"

FROM ${BASE}

ARG VERSION=8.6.1

RUN dnf install -y \
      python3-numpy \
      libstdc++ && \
    dnf clean all && rm -rf /var/cache/dnf

COPY --from=builder /usr/local /usr/local

RUN printf '/usr/local/openmm/lib\n' > /etc/ld.so.conf.d/openmm.conf && \
    ldconfig

ENV VERSION=${VERSION}

WORKDIR /workspace
USER root

CMD ["bash"]
