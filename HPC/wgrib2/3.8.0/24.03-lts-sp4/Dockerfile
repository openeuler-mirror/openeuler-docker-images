ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=3.8.0
ARG G2C_VERSION=2.3.0

RUN dnf install -y \
      gcc gcc-c++ make cmake pkgconf \
      curl ca-certificates \
      netcdf-devel libpng-devel zlib-devel \
      openjpeg2-devel libaec-devel && \
    dnf clean all

RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o /tmp/g2c.tar.gz \
      https://github.com/NOAA-EMC/NCEPLIBS-g2c/archive/refs/tags/v${G2C_VERSION}.tar.gz && \
    mkdir -p /build/g2c && \
    tar -xzf /tmp/g2c.tar.gz -C /build/g2c --strip-components=1 && \
    rm -f /tmp/g2c.tar.gz && \
    cmake -S /build/g2c -B /build/g2c/build \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_INSTALL_PREFIX=/usr/local \
      -DCMAKE_INSTALL_LIBDIR=lib \
      -DBUILD_TESTING=OFF \
      -DUTILS=OFF \
      -DUSE_PNG=ON \
      -DUSE_Jasper=OFF \
      -DUSE_OpenJPEG=ON \
      -DUSE_AEC=ON && \
    cmake --build /build/g2c/build -j$(nproc) && \
    cmake --install /build/g2c/build && \
    rm -rf /build/g2c

RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o /tmp/wgrib2.tar.gz \
      https://github.com/NOAA-EMC/wgrib2/archive/refs/tags/v${VERSION}.tar.gz && \
    mkdir -p /build/wgrib2 && \
    tar -xzf /tmp/wgrib2.tar.gz -C /build/wgrib2 --strip-components=1 && \
    rm -f /tmp/wgrib2.tar.gz && \
    cmake -S /build/wgrib2 -B /build/wgrib2/build \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_INSTALL_PREFIX=/usr/local \
      -DCMAKE_INSTALL_LIBDIR=lib \
      -DCMAKE_PREFIX_PATH=/usr/local \
      -DBUILD_TESTING=OFF \
      -DUSE_NETCDF=ON \
      -DUSE_G2CLIB_LOW=ON && \
    cmake --build /build/wgrib2/build -j$(nproc) && \
    cmake --install /build/wgrib2/build && \
    rm -rf /build/wgrib2

FROM ${BASE}

RUN dnf install -y \
      netcdf libpng openjpeg2 libaec && \
    dnf clean all

COPY --from=builder /usr/local /usr/local

RUN printf '/usr/local/lib\n' > /etc/ld.so.conf.d/wgrib2.conf && \
    ldconfig

ENV PATH=/usr/local/bin:$PATH

USER root
WORKDIR /data
CMD ["wgrib2"]
