ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=1.10.0

RUN dnf install -y \
      gcc gcc-c++ make cmake \
      curl tar \
    && dnf clean all \
    && rm -rf /var/cache/dnf

WORKDIR /opt

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o benchmark-${VERSION}.tar.gz \
      https://github.com/google/benchmark/archive/refs/tags/v${VERSION}.tar.gz \
    && echo "acc5c7c0fbed855c4aaa2d7c3c36fb82b0c15c28f4e151e3f679c2fc0aa404af  benchmark-${VERSION}.tar.gz" | sha256sum -c - \
    && tar -xzf benchmark-${VERSION}.tar.gz \
    && cmake -S benchmark-${VERSION} -B benchmark-build \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_INSTALL_PREFIX=/usr/local \
      -DCMAKE_CXX_STANDARD=17 \
      -DBUILD_SHARED_LIBS=ON \
      -DBENCHMARK_ENABLE_INSTALL=ON \
      -DBENCHMARK_ENABLE_TESTING=OFF \
      -DBENCHMARK_ENABLE_GTEST_TESTS=OFF \
    && cmake --build benchmark-build -j$(nproc) \
    && cmake --install benchmark-build \
    && mkdir -p /usr/local/share/licenses/benchmark \
    && cp benchmark-${VERSION}/LICENSE /usr/local/share/licenses/benchmark/LICENSE \
    && rm -rf benchmark-${VERSION} benchmark-build benchmark-${VERSION}.tar.gz

FROM ${BASE}

ARG VERSION=1.10.0

RUN dnf install -y \
      gcc gcc-c++ make cmake \
    && dnf clean all \
    && rm -rf /var/cache/dnf

COPY --from=builder /usr/local/ /usr/local/

RUN printf '/usr/local/lib64\n/usr/local/lib\n' > /etc/ld.so.conf.d/benchmark.conf \
    && ldconfig \
    && mkdir -p /usr/local/share/benchmark \
    && printf '%s\n' "${VERSION}" > /usr/local/share/benchmark/VERSION

USER root

CMD ["bash"]
