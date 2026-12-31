ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=26.12.11

RUN dnf install -y \
      gcc gcc-c++ make cmake \
      curl tar gzip \
    && dnf clean all \
    && rm -rf /var/cache/dnf

WORKDIR /opt

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o flatbuffers-${VERSION}.tar.gz \
      "https://github.com/google/flatbuffers/archive/refs/tags/v${VERSION}.tar.gz" \
    && mkdir flatbuffers-src \
    && tar -xzf flatbuffers-${VERSION}.tar.gz --strip-components=1 -C flatbuffers-src \
    && rm flatbuffers-${VERSION}.tar.gz

RUN cmake -S flatbuffers-src -B flatbuffers-build \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_INSTALL_PREFIX=/usr/local \
      -DFLATBUFFERS_BUILD_TESTS=OFF \
    && cmake --build flatbuffers-build -j"$(nproc)" \
    && cmake --install flatbuffers-build \
    && install -Dm644 flatbuffers-src/LICENSE /usr/local/share/licenses/flatbuffers/LICENSE \
    && /usr/local/bin/flatc --version \
    && rm -rf flatbuffers-src flatbuffers-build

FROM ${BASE}

RUN dnf install -y \
      gcc-c++ make cmake \
    && dnf clean all \
    && rm -rf /var/cache/dnf

COPY --from=builder /usr/local /usr/local

RUN printf '/usr/local/lib\n/usr/local/lib64\n' > /etc/ld.so.conf.d/flatbuffers.conf \
    && ldconfig

USER root

CMD ["bash"]
