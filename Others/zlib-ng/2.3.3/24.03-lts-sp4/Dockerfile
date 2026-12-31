ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder
ARG VERSION=2.3.3
RUN dnf install -y \
      gcc gcc-c++ make cmake \
    && dnf clean all \
    && rm -rf /var/cache/dnf
WORKDIR /src
RUN curl -fSL --connect-timeout 20 --max-time 360 --retry 3 \
      -o zlib-ng-${VERSION}.tar.gz \
      https://github.com/zlib-ng/zlib-ng/archive/refs/tags/${VERSION}.tar.gz && \
    echo "f9c65aa9c852eb8255b636fd9f07ce1c406f061ec19a2e7d508b318ca0c907d1  zlib-ng-${VERSION}.tar.gz" | sha256sum -c - && \
    tar -xzf zlib-ng-${VERSION}.tar.gz
RUN cmake -S zlib-ng-${VERSION} -B build \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_INSTALL_PREFIX=/usr \
      -DBUILD_TESTING=ON \
      -DWITH_GTEST=OFF \
      -DWITH_BENCHMARKS=OFF \
      -DINSTALL_UTILS=ON && \
    cmake --build build -j"$(nproc)" && \
    DESTDIR=/out cmake --install build

FROM ${BASE}
RUN dnf install -y \
      gcc \
    && dnf clean all \
    && rm -rf /var/cache/dnf
COPY --from=builder /out/ /
RUN ldconfig
CMD ["bash"]
