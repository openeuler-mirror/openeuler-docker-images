ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder
ARG VERSION=5.3.1
RUN dnf install -y \
      gcc gcc-c++ make cmake \
      curl tar gzip && \
    dnf clean all
RUN curl -fSL --connect-timeout 30 --retry 3 -o /tmp/kokkos-${VERSION}.tar.gz \
        https://github.com/kokkos/kokkos/releases/download/${VERSION}/kokkos-${VERSION}.tar.gz && \
    curl -fSL --connect-timeout 30 --retry 3 -o /tmp/kokkos-${VERSION}-SHA-256.txt \
        https://github.com/kokkos/kokkos/releases/download/${VERSION}/kokkos-${VERSION}-SHA-256.txt && \
    cd /tmp && grep "  kokkos-${VERSION}.tar.gz$" kokkos-${VERSION}-SHA-256.txt | sha256sum -c - && \
    tar -xzf /tmp/kokkos-${VERSION}.tar.gz -C /tmp && \
    cmake -S /tmp/kokkos-${VERSION} -B /tmp/kokkos-build \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_INSTALL_PREFIX=/usr/local \
      -DBUILD_SHARED_LIBS=ON \
      -DKokkos_ENABLE_SERIAL=ON \
      -DKokkos_ENABLE_OPENMP=ON \
      -DKokkos_ENABLE_TESTS=OFF \
      -DKokkos_ENABLE_EXAMPLES=OFF \
      -DKokkos_ENABLE_BENCHMARKS=OFF && \
    cmake --build /tmp/kokkos-build -j"$(nproc)" && \
    cmake --install /tmp/kokkos-build && \
    rm -rf /tmp/kokkos-${VERSION} /tmp/kokkos-build \
        /tmp/kokkos-${VERSION}.tar.gz /tmp/kokkos-${VERSION}-SHA-256.txt

FROM ${BASE}
RUN dnf install -y \
      gcc gcc-c++ make cmake \
      libgomp && \
    dnf clean all
COPY --from=builder /usr/local /usr/local
RUN ldconfig
ENV LD_LIBRARY_PATH=/usr/local/lib:/usr/local/lib64
USER root
WORKDIR /workspace
CMD ["bash"]
