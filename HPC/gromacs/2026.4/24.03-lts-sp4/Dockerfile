ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=2026.4

ENV PATH=/usr/lib64/openmpi/bin:$PATH
ENV LD_LIBRARY_PATH=/usr/lib64/openmpi/lib

RUN dnf install -y \
      gcc gcc-c++ make cmake \
      openmpi-devel \
      openblas-devel lapack-devel \
      fftw-devel \
      curl tar xz ca-certificates && \
    dnf clean all && \
    rm -rf /var/cache/dnf

RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o /tmp/gromacs-${VERSION}.tar.gz \
      https://github.com/gromacs/gromacs/archive/refs/tags/v${VERSION}.tar.gz && \
    mkdir -p /build/gromacs && \
    tar -xzf /tmp/gromacs-${VERSION}.tar.gz -C /build/gromacs --strip-components=1 && \
    rm -f /tmp/gromacs-${VERSION}.tar.gz

RUN cmake -S /build/gromacs -B /build/gromacs/build \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_INSTALL_PREFIX=/usr/local/gromacs \
      -DCMAKE_INSTALL_LIBDIR=lib \
      -DGMX_MPI=ON \
      -DGMX_OPENMP=ON \
      -DGMX_GPU=OFF \
      -DGMX_FFT_LIBRARY=fftw3 \
      -DGMX_BUILD_OWN_FFTW=OFF \
      -DGMXAPI=OFF \
      -DGMX_BUILD_UNITTESTS=OFF \
      -DBUILD_TESTING=OFF \
      -DGMX_BUILD_TARBALL=ON \
      -DREGRESSIONTEST_DOWNLOAD=OFF && \
    cmake --build /build/gromacs/build -j$(nproc) && \
    cmake --install /build/gromacs/build

FROM ${BASE}

RUN dnf install -y \
      openmpi \
      openblas lapack \
      fftw-libs-single \
      libgomp && \
    dnf clean all && \
    rm -rf /var/cache/dnf

COPY --from=builder /usr/local/gromacs /usr/local/gromacs

RUN ln -sf /usr/local/gromacs/bin/gmx_mpi /usr/local/bin/gmx && \
    ln -sf /usr/local/gromacs/bin/gmx_mpi /usr/local/bin/gmx_mpi

ENV PATH=/usr/local/gromacs/bin:/usr/lib64/openmpi/bin:$PATH
ENV LD_LIBRARY_PATH=/usr/local/gromacs/lib:/usr/lib64/openmpi/lib
ENV OMPI_ALLOW_RUN_AS_ROOT=1
ENV OMPI_ALLOW_RUN_AS_ROOT_CONFIRM=1

WORKDIR /workspace

USER root

CMD ["/bin/bash"]
