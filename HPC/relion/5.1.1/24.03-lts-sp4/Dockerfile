ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=5.1.1

ENV PATH=/usr/lib64/openmpi/bin:$PATH
ENV LD_LIBRARY_PATH=/usr/lib64/openmpi/lib

RUN dnf install -y \
      gcc gcc-c++ make cmake \
      openmpi-devel \
      fftw-devel \
      libtiff-devel libpng-devel libjpeg-turbo-devel \
      fltk-devel libX11-devel libXft-devel libXext-devel \
      ghostscript pbzip2 xz zstd \
      curl tar ca-certificates && \
    dnf clean all && \
    rm -rf /var/cache/dnf

RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o /tmp/relion-${VERSION}.tar.gz \
      https://github.com/3dem/relion/archive/refs/tags/${VERSION}.tar.gz && \
    mkdir -p /build/relion && \
    tar -xzf /tmp/relion-${VERSION}.tar.gz -C /build/relion --strip-components=1 && \
    rm -f /tmp/relion-${VERSION}.tar.gz

RUN cmake -S /build/relion -B /build/relion/build \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_INSTALL_PREFIX=/usr/local \
      -DBUILD_SHARED_LIBS=ON \
      -DCUDA=OFF \
      -DPYTHON_EXE_PATH=/usr/bin/python3 \
      -DFETCH_WEIGHTS=OFF \
      -DBUILD_TESTS=OFF && \
    cmake --build /build/relion/build -j$(nproc) && \
    cmake --install /build/relion/build

FROM ${BASE}

RUN dnf install -y \
      openmpi \
      fftw-libs-double fftw-libs-single \
      libtiff libpng libjpeg-turbo \
      fltk \
      ghostscript pbzip2 xz zstd \
      libgomp && \
    dnf clean all && \
    rm -rf /var/cache/dnf

COPY --from=builder /usr/local /usr/local

ENV PATH=/usr/local/bin:/usr/lib64/openmpi/bin:$PATH
ENV LD_LIBRARY_PATH=/usr/local/lib:/usr/lib64/openmpi/lib
ENV OMPI_ALLOW_RUN_AS_ROOT=1
ENV OMPI_ALLOW_RUN_AS_ROOT_CONFIRM=1

WORKDIR /workspace

USER root

CMD ["/bin/bash"]
