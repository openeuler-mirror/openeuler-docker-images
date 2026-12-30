ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=3.0.8

ENV PATH=/usr/lib64/qt5/bin:$PATH

RUN dnf install -y \
      gcc gcc-c++ make pkgconf \
      python3 \
      eigen3-devel zlib-devel fftw-devel libpng-devel libtiff-devel \
      qt5-qtbase-devel qt5-qtsvg-devel mesa-libGL-devel \
      curl ca-certificates && \
    dnf clean all && \
    rm -rf /var/cache/dnf

RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o /tmp/mrtrix3-${VERSION}.tar.gz \
      https://github.com/MRtrix3/mrtrix3/archive/refs/tags/${VERSION}.tar.gz && \
    mkdir -p /opt/mrtrix3 && \
    tar -xzf /tmp/mrtrix3-${VERSION}.tar.gz -C /opt/mrtrix3 --strip-components=1 && \
    rm -f /tmp/mrtrix3-${VERSION}.tar.gz

WORKDIR /opt/mrtrix3

RUN python3 ./configure && \
    NUMBER_OF_PROCESSORS=$(nproc) python3 ./build -persistent -nopaginate && \
    rm -rf tmp

FROM ${BASE}

RUN dnf install -y \
      fftw-libs libpng libtiff zlib \
      qt5-qtbase qt5-qtbase-gui qt5-qtsvg mesa-libGL \
      python3 python3-unversioned-command \
      less procps-ng file && \
    dnf clean all && \
    rm -rf /var/cache/dnf

COPY --from=builder /opt/mrtrix3 /opt/mrtrix3

ENV PATH=/opt/mrtrix3/bin:$PATH

WORKDIR /workspace

USER root

CMD ["/bin/bash"]
