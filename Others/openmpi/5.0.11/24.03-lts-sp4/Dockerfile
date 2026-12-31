ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=5.0.11

RUN dnf install -y \
      gcc gcc-c++ make \
      perl flex bison \
      findutils which file \
      curl tar bzip2 gzip && \
    dnf clean all && \
    rm -rf /var/cache/dnf

RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o /tmp/openmpi-${VERSION}.tar.bz2 \
      https://download.open-mpi.org/release/open-mpi/v5.0/openmpi-${VERSION}.tar.bz2 && \
    printf '%s  %s\n' 'e668a3c4acd50c41dc204c8a6dd98a611e0f26af89cf677577fa9be8a2698003' "/tmp/openmpi-${VERSION}.tar.bz2" | sha256sum -c - && \
    mkdir -p /build/openmpi && \
    tar -xjf /tmp/openmpi-${VERSION}.tar.bz2 -C /build/openmpi --strip-components=1 && \
    rm -f /tmp/openmpi-${VERSION}.tar.bz2 && \
    cd /build/openmpi && \
    ./configure \
      --prefix=/usr/local \
      --disable-mpi-fortran \
      --with-hwloc=internal \
      --with-libevent=internal \
      --with-pmix=internal \
      --with-prrte=internal && \
    make -j"$(nproc)" && \
    make install && \
    rm -rf /build/openmpi

FROM ${BASE}

RUN dnf install -y \
      gcc gcc-c++ make && \
    dnf clean all && \
    rm -rf /var/cache/dnf

COPY --from=builder /usr/local /usr/local

RUN echo /usr/local/lib > /etc/ld.so.conf.d/openmpi.conf && \
    ldconfig

ENV PATH=/usr/local/bin:$PATH
ENV LD_LIBRARY_PATH=/usr/local/lib
ENV OMPI_ALLOW_RUN_AS_ROOT=1
ENV OMPI_ALLOW_RUN_AS_ROOT_CONFIRM=1

WORKDIR /workspace

USER root

CMD ["bash"]
