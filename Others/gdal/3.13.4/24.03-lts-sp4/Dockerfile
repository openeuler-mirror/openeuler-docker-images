ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=3.13.4

RUN dnf install -y --setopt=install_weak_deps=False \
      gcc gcc-c++ make cmake ninja-build pkgconf \
      zlib-devel sqlite-devel libcurl-devel openssl-devel \
      expat-devel libxml2-devel xerces-c-devel \
      proj-devel geos-devel libspatialite-devel libpq-devel \
      libtiff-devel libjpeg-turbo-devel libpng-devel openjpeg2-devel libwebp-devel \
      zstd-devel xz-devel \
      netcdf-devel hdf5-devel cfitsio-devel \
      python3-devel python3-numpy python3-setuptools swig \
    && dnf clean all \
    && rm -rf /var/cache/dnf

WORKDIR /opt

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o gdal-${VERSION}.tar.gz \
      https://github.com/OSGeo/gdal/releases/download/v${VERSION}/gdal-${VERSION}.tar.gz \
    && echo "bff41bbede21a6676b503e276ac901f7  gdal-${VERSION}.tar.gz" | md5sum -c - \
    && tar -zxf gdal-${VERSION}.tar.gz \
    && rm gdal-${VERSION}.tar.gz

RUN cmake -S /opt/gdal-${VERSION} -B /opt/gdal-build \
      -G Ninja \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_INSTALL_PREFIX=/usr/local \
      -DBUILD_SHARED_LIBS=ON \
      -DBUILD_PYTHON_BINDINGS=ON \
      -DBUILD_TESTING=OFF \
    && cmake --build /opt/gdal-build -j$(nproc) \
    && DESTDIR=/opt/gdal-root cmake --install /opt/gdal-build \
    && mkdir -p /opt/gdal-root/usr/local/share/licenses/gdal \
    && cp /opt/gdal-${VERSION}/LICENSE.TXT /opt/gdal-root/usr/local/share/licenses/gdal/LICENSE.TXT

FROM ${BASE}

ARG VERSION=3.13.4

RUN dnf install -y --setopt=install_weak_deps=False \
      proj proj-data geos sqlite curl ca-certificates \
      libtiff libjpeg-turbo libpng openjpeg2 libwebp \
      zstd zlib openssl-libs xz-libs \
      expat xerces-c libxml2 \
      netcdf hdf5 cfitsio libpq libspatialite \
      python3 python3-numpy \
    && dnf clean all \
    && rm -rf /var/cache/dnf

COPY --from=builder /opt/gdal-root/usr/ /usr/

RUN printf '/usr/local/lib64\n/usr/local/lib\n' > /etc/ld.so.conf.d/gdal.conf \
    && ldconfig

ENV PKG_CONFIG_PATH=/usr/local/lib64/pkgconfig:/usr/local/lib/pkgconfig

WORKDIR /workspace

USER root

CMD ["bash"]
