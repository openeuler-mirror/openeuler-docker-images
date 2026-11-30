ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

# At this monment, cubep3m has no release
# we might as well consider the `421d8f2` commit as version 421d8f2
ARG VERSION=421d8f2
ARG TARGETARCH
ARG BUILD_ARG
RUN yum install -y git gfortran openmpi-devel make && \
    curl -fSL -o /tmp/fftw-2.1.5.tar.gz https://fftw.org/pub/fftw/fftw-2.1.5.tar.gz && \
    cd /tmp && tar xvf fftw-2.1.5.tar.gz && \
    cd fftw-2.1.5 && \
    if [ "$TARGETARCH" = "arm64" ]; then \
        BUILD_ARG="--build=aarch64-unknown-linux-gnu"; \
    fi; \
    ./configure \
        ${BUILD_ARG} \
        --enable-mpi \
        --enable-shared \
        --enable-type-prefix \
        --enable-threads \
        --enable-float && \
    make -j "$(nproc)" && make install && \
    echo "/usr/local/lib" > /etc/ld.so.conf.d/fftw2.conf && ldconfig && \
    rm -rf /tmp/fftw* && \
    yum clean all

WORKDIR /opt
RUN git clone https://github.com/jharno/cubep3m && \
    cd cubep3m && git checkout ${VERSION} && source ./README && \
    cd source_threads && \
    sed -i 's|^LDLIBS=.*|LDLIBS= -lsrfftw_mpi -lsrfftw -lsfftw_mpi -lsfftw -lm -ldl|' Makefile_gfortran_fftw3 && \
    sed -i 's|^FFLAGS=-cpp|FFLAGS=-fopenmp -cpp|' Makefile_gfortran_fftw3 && \
    sed -i 's/call time(t)/call date_and_time(t)/' timers.f90 && \
    make -f Makefile_gfortran_fftw3

WORKDIR /opt/cubep3m
