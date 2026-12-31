ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS build

ARG VERSION=2.3.1

RUN dnf install -y \
      cmake gcc-c++ make \
      protobuf protobuf-lite protobuf-devel protobuf-compiler \
      snappy-devel lz4-devel zstd-devel zlib-devel \
      curl tar \
      && dnf clean all

WORKDIR /opt/orc

ENV ORC_FORMAT_URL=/opt/orc/orc-format-1.1.1.tar.gz

RUN curl -fSL --connect-timeout 30 --retry 3 -o orc-format-1.1.1.tar.gz https://dlcdn.apache.org/orc/orc-format-1.1.1/orc-format-1.1.1.tar.gz && \
    echo "584dfe2a4202946178fd8fc7d1239be7805b9ed4596ab2042dee739e7880992b  orc-format-1.1.1.tar.gz" | sha256sum -c - && \
    curl -fSL --connect-timeout 30 --retry 3 -o orc-${VERSION}.tar.gz https://github.com/apache/orc/archive/refs/tags/v${VERSION}.tar.gz && \
    tar -zxf orc-${VERSION}.tar.gz && \
    mkdir build && cd build && \
    cmake ../orc-${VERSION} \
      -DCMAKE_BUILD_TYPE=RELEASE \
      -DCMAKE_INSTALL_PREFIX=/usr \
      -DBUILD_JAVA=OFF \
      -DBUILD_CPP_TESTS=OFF \
      -DSTOP_BUILD_ON_WARNING=OFF \
      -DINSTALL_VENDORED_LIBS=OFF \
      -DORC_PREFER_STATIC_PROTOBUF=OFF \
      -DORC_PREFER_STATIC_SNAPPY=OFF \
      -DORC_PREFER_STATIC_LZ4=OFF \
      -DORC_PREFER_STATIC_ZSTD=OFF \
      -DORC_PREFER_STATIC_ZLIB=OFF \
      -DPROTOBUF_HOME=/usr \
      -DSNAPPY_HOME=/usr \
      -DZLIB_HOME=/usr \
      -DLZ4_HOME=/usr \
      -DZSTD_HOME=/usr && \
    make -j$(nproc) && \
    make install DESTDIR=/opt/stage

FROM ${BASE}

RUN dnf install -y \
      protobuf snappy lz4 zstd zlib \
      && dnf clean all

COPY --from=build /opt/stage/usr /usr

RUN ldconfig

USER root

CMD ["bash"]
