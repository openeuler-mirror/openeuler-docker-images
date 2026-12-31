ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder
ARG VERSION=2.11.0
RUN dnf install -y \
      gcc make cmake \
      xz curl \
    && dnf clean all

WORKDIR /build

RUN curl -fSL --connect-timeout 30 --max-time 300 --retry 3 --retry-delay 5 \
      -o expat-${VERSION}.tar.xz \
      https://github.com/libexpat/libexpat/releases/download/R_2_11_0/expat-${VERSION}.tar.xz \
    && echo "61e7614b602201c28a189dafee78f5bceaee192bbde46a930752ff09cf5542fa  expat-${VERSION}.tar.xz" | sha256sum -c - \
    && tar -xJf expat-${VERSION}.tar.xz \
    && rm -f expat-${VERSION}.tar.xz

RUN cmake -S expat-${VERSION} -B build \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_INSTALL_PREFIX=/usr/local \
      -DCMAKE_INSTALL_LIBDIR=lib \
      -DEXPAT_BUILD_DOCS=OFF \
      -DEXPAT_BUILD_EXAMPLES=OFF \
      -DEXPAT_BUILD_TESTS=OFF \
      -DEXPAT_BUILD_TOOLS=ON \
      -DEXPAT_BUILD_PKGCONFIG=ON \
      -DEXPAT_ENABLE_INSTALL=ON \
      -DEXPAT_SHARED_LIBS=ON \
    && cmake --build build -j$(nproc) \
    && cmake --install build

FROM ${BASE}
RUN dnf install -y \
      gcc gcc-c++ make pkg-config \
    && dnf clean all

COPY --from=builder /usr/local /usr/local
ENV LD_LIBRARY_PATH=/usr/local/lib \
    LIBRARY_PATH=/usr/local/lib \
    PKG_CONFIG_PATH=/usr/local/lib/pkgconfig \
    CMAKE_PREFIX_PATH=/usr/local
WORKDIR /opt
CMD ["bash"]
