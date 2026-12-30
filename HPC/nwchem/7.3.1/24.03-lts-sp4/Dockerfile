ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=7.3.1
ARG SCALAPACK_COMMIT=a23c2cdc6586c427686f6097ae66bb54ef693571
ARG SCALAPACK_SHA256=b109f53c964526193f11155dcf57f4ca119c534be6ac9890774de3ea9d45aeae

ENV NWCHEM_TOP=/opt/nwchem \
    NWCHEM_TARGET=LINUX64 \
    NWCHEM_MODULES=all \
    USE_MPI=y \
    USE_64TO32=y \
    ARMCI_NETWORK=MPI-TS \
    USE_NOIO=y \
    BLAS_SIZE=4 \
    SCALAPACK_SIZE=4 \
    BUILD_SCALAPACK=y \
    BLASOPT=-lopenblas \
    LAPACK_LIB=-lopenblas \
    BLAS_LIB=-lopenblas \
    FC=gfortran \
    CC=gcc \
    OMPI_FC=gfortran \
    OMPI_CC=gcc \
    MPICH_FC=gfortran \
    MPICH_CC=gcc

RUN dnf install -y \
      gcc gcc-c++ gcc-gfortran \
      make cmake patch \
      openmpi-devel \
      openblas-devel \
      curl ca-certificates bzip2 tar findutils diffutils && \
    dnf clean all && \
    rm -rf /var/cache/dnf

RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o /tmp/nwchem.tar.bz2 \
      https://github.com/nwchemgit/nwchem/releases/download/v${VERSION}-release/nwchem-${VERSION}-release.revision-23c3b41b-srconly.2025-11-06.tar.bz2 && \
    echo "41a92906cbd51137d93ccbd162c9986d  /tmp/nwchem.tar.bz2" | md5sum -c - && \
    mkdir -p /opt/nwchem && \
    tar -xjf /tmp/nwchem.tar.bz2 -C /opt/nwchem --strip-components=1 && \
    rm -f /tmp/nwchem.tar.bz2

RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o /opt/nwchem/src/libext/scalapack/scalapack-${SCALAPACK_COMMIT}.tar.gz \
      https://github.com/Reference-ScaLAPACK/scalapack/archive/${SCALAPACK_COMMIT}.tar.gz && \
    echo "${SCALAPACK_SHA256}  /opt/nwchem/src/libext/scalapack/scalapack-${SCALAPACK_COMMIT}.tar.gz" | sha256sum -c -

WORKDIR /opt/nwchem/src

RUN make nwchem_config NWCHEM_MODULES=all && \
    make FOPTIMIZE="-O1 -fno-aggressive-loop-optimizations" -j$(nproc)

RUN mkdir -p /opt/nwchem/install/bin /opt/nwchem/install/data && \
    cp /opt/nwchem/bin/LINUX64/nwchem /opt/nwchem/install/bin/ && \
    cp -r /opt/nwchem/src/basis/libraries /opt/nwchem/install/data/ && \
    cp -r /opt/nwchem/src/basis/libraries.bse /opt/nwchem/install/data/ && \
    cp -r /opt/nwchem/src/data/. /opt/nwchem/install/data/ && \
    cp -r /opt/nwchem/src/nwpw/libraryps /opt/nwchem/install/data/

FROM ${BASE}

RUN dnf install -y \
      openmpi \
      openblas \
      libgfortran && \
    dnf clean all && \
    rm -rf /var/cache/dnf

COPY --from=builder /opt/nwchem/install/ /opt/nwchem/

RUN ln -s /opt/nwchem/bin/nwchem /usr/local/bin/nwchem && \
    printf '%s\n' \
      'nwchem_basis_library /opt/nwchem/data/libraries/' \
      'nwchem_nwpw_library /opt/nwchem/data/libraryps/' \
      'ffield amber' \
      'amber_1 /opt/nwchem/data/amber_s/' \
      'amber_2 /opt/nwchem/data/amber_q/' \
      'amber_3 /opt/nwchem/data/amber_x/' \
      'amber_4 /opt/nwchem/data/amber_u/' \
      'spce /opt/nwchem/data/solvents/spce.rst' \
      'charmm_s /opt/nwchem/data/charmm_s/' \
      'charmm_x /opt/nwchem/data/charmm_x/' \
      > /etc/nwchemrc

ENV OMPI_ALLOW_RUN_AS_ROOT=1 \
    OMPI_ALLOW_RUN_AS_ROOT_CONFIRM=1 \
    OMPI_MCA_btl_vader_single_copy_mechanism=none \
    OMP_NUM_THREADS=1 \
    NWCHEM_BASIS_LIBRARY=/opt/nwchem/data/libraries/ \
    NWCHEM_NWPW_LIBRARY=/opt/nwchem/data/libraryps/

WORKDIR /data

USER root

ENTRYPOINT ["nwchem"]
