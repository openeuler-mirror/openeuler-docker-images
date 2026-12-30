ARG BASE=openeuler/openeuler:24.03-lts-sp4

FROM ${BASE} AS build
ARG VERSION=3.15.1
RUN dnf install -y \
        gcc-c++ \
        cmake make \
        curl \
        && dnf clean all

WORKDIR /opt

RUN curl -fSL --retry 3 --connect-timeout 10 \
        -o geos.tar.bz2 https://github.com/libgeos/geos/releases/download/${VERSION}/geos-${VERSION}.tar.bz2 && \
    echo "8eb6dc2ea78b00c2f5109c6b0dba9e028c60bad42d7b1b0cc9952b12dc71f571  geos.tar.bz2" | sha256sum -c - && \
    tar -xjf geos.tar.bz2 && \
    cmake -S geos-${VERSION} -B geos-build \
        -DCMAKE_BUILD_TYPE=Release \
        -DBUILD_TESTING=OFF \
        -DCMAKE_INSTALL_PREFIX=/usr/local \
        -DCMAKE_INSTALL_LIBDIR=lib && \
    cmake --build geos-build -j"$(nproc)" && \
    cmake --build geos-build --target install && \
    rm -rf geos-${VERSION} geos-build geos.tar.bz2

FROM ${BASE}
RUN dnf install -y \
        gcc-c++ \
        cmake make \
        && dnf clean all

COPY --from=build /usr/local/include /usr/local/include
COPY --from=build /usr/local/lib /usr/local/lib
COPY --from=build /usr/local/bin/geos-config /usr/local/bin/geos-config

RUN echo "/usr/local/lib" > /etc/ld.so.conf.d/geos.conf && \
    ldconfig

USER root

CMD ["bash"]
