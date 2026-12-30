ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=7.6

ENV PATH=/usr/lib64/openmpi/bin:$PATH

RUN dnf install -y \
      gcc gcc-gfortran make cmake \
      git ca-certificates \
      openmpi-devel \
      openblas-devel fftw-devel && \
    dnf clean all && \
    rm -rf /var/cache/dnf

RUN for i in 1 2 3; do \
      timeout 900 git -c http.lowSpeedLimit=1000 -c http.lowSpeedTime=30 clone \
        --depth 1 --branch qe-${VERSION} \
        https://github.com/qef/q-e.git /build/qe && break; \
      rm -rf /build/qe; \
      if [ "$i" = "3" ]; then exit 1; fi; \
      sleep 5; \
    done

RUN cd /build/qe && \
    for i in 1 2 3; do \
      timeout 900 git -c http.lowSpeedLimit=1000 -c http.lowSpeedTime=30 submodule update \
        --init external/wannier90 external/mbd external/devxlib && break; \
      if [ "$i" = "3" ]; then exit 1; fi; \
      sleep 5; \
    done

RUN cmake -S /build/qe -B /build/qe/build \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_INSTALL_PREFIX=/usr/local \
      -DCMAKE_C_COMPILER=mpicc \
      -DCMAKE_Fortran_COMPILER=mpif90 \
      -DQE_ENABLE_MPI=ON \
      -DQE_ENABLE_OPENMP=OFF \
      -DQE_ENABLE_SCALAPACK=OFF \
      -DQE_ENABLE_LIBXC=OFF \
      -DQE_ENABLE_HDF5=OFF \
      -DQE_ENABLE_TEST=OFF \
      -DQE_FFTW_VENDOR=FFTW3 && \
    cmake --build /build/qe/build -j$(nproc) && \
    cmake --install /build/qe/build

FROM ${BASE}

RUN dnf install -y \
      openmpi \
      openblas fftw \
      libgfortran && \
    dnf clean all && \
    rm -rf /var/cache/dnf

COPY --from=builder /usr/local/ /usr/local/
COPY --from=builder /build/qe/pseudo/ /usr/local/share/espresso/pseudo/

ENV PATH=/usr/lib64/openmpi/bin:$PATH
ENV LD_LIBRARY_PATH=/usr/lib64/openmpi/lib:/usr/local/lib:/usr/local/lib64
ENV ESPRESSO_PSEUDO=/usr/local/share/espresso/pseudo
ENV OMPI_ALLOW_RUN_AS_ROOT=1
ENV OMPI_ALLOW_RUN_AS_ROOT_CONFIRM=1

WORKDIR /workspace

USER root

CMD ["/bin/bash"]
