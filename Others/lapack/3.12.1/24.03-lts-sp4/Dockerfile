ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=3.12.1

RUN dnf install -y \
      gcc gcc-gfortran make cmake \
      curl \
    && dnf clean all \
    && rm -rf /var/cache/dnf

WORKDIR /opt

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o lapack-${VERSION}.tar.gz \
      https://github.com/Reference-LAPACK/lapack/archive/refs/tags/v${VERSION}.tar.gz \
    && tar -xzf lapack-${VERSION}.tar.gz \
    && sed -i 's/set(LAPACK_PATCH_VERSION 0)/set(LAPACK_PATCH_VERSION 1)/' lapack-${VERSION}/CMakeLists.txt \
    && cmake -S lapack-${VERSION} -B lapack-build \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_INSTALL_PREFIX=/usr/local \
      -DCMAKE_INSTALL_LIBDIR=lib64 \
      -DBUILD_SHARED_LIBS=ON \
      -DCBLAS=ON \
      -DLAPACKE=ON \
      -DBUILD_TESTING=OFF \
    && cmake --build lapack-build -j"$(nproc)" \
    && cmake --install lapack-build \
    && mkdir -p /usr/local/share/licenses/lapack \
    && cp lapack-${VERSION}/LICENSE /usr/local/share/licenses/lapack/LICENSE \
    && mkdir -p /usr/local/share/lapack \
    && printf '%s\n' "${VERSION}" > /usr/local/share/lapack/VERSION \
    && rm -rf lapack-${VERSION} lapack-build lapack-${VERSION}.tar.gz

FROM ${BASE}

ARG VERSION=3.12.1

RUN dnf install -y \
      gcc gcc-gfortran make cmake \
    && dnf clean all \
    && rm -rf /var/cache/dnf

COPY --from=builder /usr/local/ /usr/local/

RUN printf '/usr/local/lib64\n' > /etc/ld.so.conf.d/lapack.conf \
    && ldconfig

ENV LD_LIBRARY_PATH=/usr/local/lib64

USER root

CMD ["bash"]
