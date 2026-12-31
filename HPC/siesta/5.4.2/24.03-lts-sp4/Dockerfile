ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=5.4.2
ARG LIBXC_VERSION=7.0.0
ARG SCALAPACK_COMMIT=a23c2cdc6586c427686f6097ae66bb54ef693571
ARG SCALAPACK_SHA256=b109f53c964526193f11155dcf57f4ca119c534be6ac9890774de3ea9d45aeae
ARG NETCDF_FORTRAN_VERSION=4.6.2
ARG LIBFDF_VERSION=0.5.1
ARG XMLF90_VERSION=1.6.3
ARG LIBPSML_VERSION=2.0.1
ARG LIBGRIDXC_VERSION=2.0.2

ENV PATH=/usr/local/bin:/usr/lib64/openmpi/bin:${PATH}
ENV PKG_CONFIG_PATH=/usr/local/lib/pkgconfig:/usr/local/lib64/pkgconfig:/usr/lib64/openmpi/lib/pkgconfig
ENV CMAKE_PREFIX_PATH=/usr/local
ENV LD_LIBRARY_PATH=/usr/local/lib:/usr/local/lib64:/usr/lib64/openmpi/lib

RUN dnf install -y \
      gcc gcc-c++ gcc-gfortran \
      make cmake pkgconf \
      openmpi-devel \
      openblas-devel \
      netcdf-openmpi-devel \
      hdf5-openmpi-devel \
      curl ca-certificates tar gzip findutils diffutils && \
    dnf clean all && \
    rm -rf /var/cache/dnf

RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o /tmp/libxc-${LIBXC_VERSION}.tar.gz \
      https://forge.abinit.org/libxc-${LIBXC_VERSION}.tar.gz && \
    echo "bfed96a2fb2c1207a6a3672269a9c7f8  /tmp/libxc-${LIBXC_VERSION}.tar.gz" | md5sum -c - && \
    mkdir -p /build/libxc && \
    tar -xzf /tmp/libxc-${LIBXC_VERSION}.tar.gz -C /build/libxc --strip-components=1 && \
    rm -f /tmp/libxc-${LIBXC_VERSION}.tar.gz && \
    cmake -S /build/libxc -B /build/libxc/build \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_INSTALL_PREFIX=/usr/local \
      -DBUILD_SHARED_LIBS=ON \
      -DENABLE_FORTRAN=ON \
      -DENABLE_PYTHON=OFF \
      -DENABLE_XHOST=OFF \
      -DBUILD_TESTING=OFF && \
    cmake --build /build/libxc/build -j$(nproc) && \
    cmake --install /build/libxc/build && \
    rm -rf /build/libxc

RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o /tmp/scalapack-${SCALAPACK_COMMIT}.tar.gz \
      https://github.com/Reference-ScaLAPACK/scalapack/archive/${SCALAPACK_COMMIT}.tar.gz && \
    echo "${SCALAPACK_SHA256}  /tmp/scalapack-${SCALAPACK_COMMIT}.tar.gz" | sha256sum -c - && \
    mkdir -p /build/scalapack && \
    tar -xzf /tmp/scalapack-${SCALAPACK_COMMIT}.tar.gz -C /build/scalapack --strip-components=1 && \
    rm -f /tmp/scalapack-${SCALAPACK_COMMIT}.tar.gz && \
    cmake -S /build/scalapack -B /build/scalapack/build \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_INSTALL_PREFIX=/usr/local \
      -DCMAKE_C_COMPILER=mpicc \
      -DCMAKE_Fortran_COMPILER=mpifort \
      -DCMAKE_Fortran_FLAGS=-fallow-argument-mismatch \
      -DBUILD_SHARED_LIBS=ON \
      -DSCALAPACK_BUILD_TESTS=OFF \
      -DUSE_OPTIMIZED_LAPACK_BLAS=ON \
      -DBLAS_LIBRARIES=/usr/lib64/libopenblas.so \
      -DLAPACK_LIBRARIES=/usr/lib64/libopenblas.so && \
    cmake --build /build/scalapack/build -j$(nproc) && \
    cmake --install /build/scalapack/build && \
    rm -rf /build/scalapack

RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o /tmp/netcdf-fortran-${NETCDF_FORTRAN_VERSION}.tar.gz \
      https://downloads.unidata.ucar.edu/netcdf-fortran/${NETCDF_FORTRAN_VERSION}/netcdf-fortran-${NETCDF_FORTRAN_VERSION}.tar.gz && \
    echo "0e46a1f42a888ca2ebdb51a9c8ff70b8  /tmp/netcdf-fortran-${NETCDF_FORTRAN_VERSION}.tar.gz" | md5sum -c - && \
    mkdir -p /build/netcdf-fortran && \
    tar -xzf /tmp/netcdf-fortran-${NETCDF_FORTRAN_VERSION}.tar.gz -C /build/netcdf-fortran --strip-components=1 && \
    rm -f /tmp/netcdf-fortran-${NETCDF_FORTRAN_VERSION}.tar.gz && \
    cd /build/netcdf-fortran && \
    ./configure \
      --prefix=/usr/local \
      --libdir=/usr/local/lib \
      --includedir=/usr/local/include \
      --disable-static --enable-shared \
      CC=mpicc CXX=mpicxx FC=mpifort \
      CPPFLAGS="$(nc-config --cflags) $(pkg-config --cflags ompi)" \
      LDFLAGS="-L/usr/lib64/openmpi/lib -Wl,-rpath,/usr/lib64/openmpi/lib" && \
    make -j$(nproc) && \
    make install && \
    rm -rf /build/netcdf-fortran

RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o /tmp/siesta-${VERSION}.tar.gz \
      https://gitlab.com/siesta-project/siesta/-/releases/${VERSION}/downloads/siesta-${VERSION}.tar.gz && \
    echo "9cd855bd2702b69785588931aa06e4c1b1036f11b5ef7b01ecc29a7218a38d3f  /tmp/siesta-${VERSION}.tar.gz" | sha256sum -c - && \
    mkdir -p /build/siesta && \
    tar -xzf /tmp/siesta-${VERSION}.tar.gz -C /build/siesta --strip-components=1 && \
    rm -f /tmp/siesta-${VERSION}.tar.gz && \
    curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o /tmp/libfdf-${LIBFDF_VERSION}.tar.gz \
      https://gitlab.com/siesta-project/libraries/libfdf/-/archive/${LIBFDF_VERSION}/libfdf-${LIBFDF_VERSION}.tar.gz && \
    tar -xzf /tmp/libfdf-${LIBFDF_VERSION}.tar.gz -C /build/siesta/External/libfdf --strip-components=1 && \
    rm -f /tmp/libfdf-${LIBFDF_VERSION}.tar.gz && \
    curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o /tmp/xmlf90-${XMLF90_VERSION}.tar.gz \
      https://gitlab.com/siesta-project/libraries/xmlf90/-/archive/${XMLF90_VERSION}/xmlf90-${XMLF90_VERSION}.tar.gz && \
    tar -xzf /tmp/xmlf90-${XMLF90_VERSION}.tar.gz -C /build/siesta/External/xmlf90 --strip-components=1 && \
    rm -f /tmp/xmlf90-${XMLF90_VERSION}.tar.gz && \
    curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o /tmp/libpsml-${LIBPSML_VERSION}.tar.gz \
      https://gitlab.com/siesta-project/libraries/libpsml/-/archive/${LIBPSML_VERSION}/libpsml-${LIBPSML_VERSION}.tar.gz && \
    tar -xzf /tmp/libpsml-${LIBPSML_VERSION}.tar.gz -C /build/siesta/External/libpsml --strip-components=1 && \
    rm -f /tmp/libpsml-${LIBPSML_VERSION}.tar.gz && \
    curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o /tmp/libgridxc-${LIBGRIDXC_VERSION}.tar.gz \
      https://gitlab.com/siesta-project/libraries/libgridxc/-/archive/${LIBGRIDXC_VERSION}/libgridxc-${LIBGRIDXC_VERSION}.tar.gz && \
    tar -xzf /tmp/libgridxc-${LIBGRIDXC_VERSION}.tar.gz -C /build/siesta/External/libgridxc --strip-components=1 && \
    rm -f /tmp/libgridxc-${LIBGRIDXC_VERSION}.tar.gz && \
    cmake -S /build/siesta -B /build/siesta/build \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_INSTALL_PREFIX=/usr/local \
      -DCMAKE_C_COMPILER=mpicc \
      -DCMAKE_Fortran_COMPILER=mpifort \
      -DCMAKE_PREFIX_PATH=/usr/local \
      -DSIESTA_TESTS=OFF \
      -DSIESTA_WITH_MPI=ON \
      -DSIESTA_WITH_NETCDF=ON \
      -DSIESTA_WITH_LIBXC=ON \
      -DSIESTA_WITH_ELSI=OFF \
      -DSIESTA_WITH_ELPA=OFF \
      -DSIESTA_WITH_FLOOK=OFF \
      -DSIESTA_WITH_DFTD3=OFF \
      -DSIESTA_WITH_HOST_OPTIMIZATION=OFF \
      -DSIESTA_FIND_METHOD="cmake;pkgconf;source" \
      -DBLAS_LIBRARY=/usr/lib64/libopenblas.so \
      -DLAPACK_LIBRARY=/usr/lib64/libopenblas.so \
      -DSCALAPACK_LIBRARY=scalapack \
      -DSCALAPACK_LIBRARY_DIR=/usr/local/lib \
      -DNetCDF_C_INCLUDE_FILE="$(nc-config --includedir)/netcdf.h" \
      -DNetCDF_Fortran_INCLUDE_FILE=/usr/local/include/netcdf.mod \
      -DNetCDF_C_LIBRARY="$(nc-config --libdir)/libnetcdf.so" \
      -DNetCDF_Fortran_LIBRARY=/usr/local/lib/libnetcdff.so && \
    cmake --build /build/siesta/build -j$(nproc) && \
    cmake --install /build/siesta/build && \
    mkdir -p /usr/local/share/siesta && \
    cp /build/siesta/COPYING /build/siesta/NOTICE.txt /usr/local/share/siesta/ && \
    rm -rf /build/siesta

FROM ${BASE}

RUN dnf install -y \
      openmpi \
      openblas \
      netcdf-openmpi \
      hdf5-openmpi \
      libgfortran && \
    dnf clean all && \
    rm -rf /var/cache/dnf

COPY --from=builder /usr/local/ /usr/local/

ENV PATH=/usr/local/bin:/usr/lib64/openmpi/bin:${PATH}
ENV LD_LIBRARY_PATH=/usr/local/lib:/usr/local/lib64:/usr/lib64/openmpi/lib
ENV OMPI_ALLOW_RUN_AS_ROOT=1
ENV OMPI_ALLOW_RUN_AS_ROOT_CONFIRM=1
ENV OMPI_MCA_btl_vader_single_copy_mechanism=none

WORKDIR /workspace

USER root

CMD ["/bin/bash"]
