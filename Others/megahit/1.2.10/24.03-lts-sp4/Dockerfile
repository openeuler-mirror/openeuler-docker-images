ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=1.2.10

RUN dnf install -y \
      gcc gcc-c++ make cmake \
      zlib-devel && \
    dnf clean all

WORKDIR /opt/megahit

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o megahit.tar.gz \
      https://github.com/voutcn/megahit/archive/refs/tags/${VERSION}.tar.gz && \
    echo "9b197166bea1df7b75c755b4864009e7e0b6f7cda958a43ba53f26307c414b00  megahit.tar.gz" | sha256sum -c - && \
    tar -xzf megahit.tar.gz --strip-components=1 && \
    rm -f megahit.tar.gz

RUN cmake -S . -B build -DCMAKE_BUILD_TYPE=Release && \
    cmake --build build -j"$(nproc)" && \
    cmake --install build && \
    cd /tmp && \
    megahit --test && \
    megahit --test --kmin-1pass

FROM ${BASE}

ARG VERSION=1.2.10

COPY --from=builder /usr/local/bin/megahit /usr/local/bin/megahit
COPY --from=builder /usr/local/bin/megahit_core /usr/local/bin/megahit_core
COPY --from=builder /usr/local/bin/megahit_core_popcnt /usr/local/bin/megahit_core_popcnt
COPY --from=builder /usr/local/bin/megahit_core_no_hw_accel /usr/local/bin/megahit_core_no_hw_accel
COPY --from=builder /usr/local/bin/megahit_toolkit /usr/local/bin/megahit_toolkit
COPY --from=builder /usr/local/share/megahit /usr/local/share/megahit

WORKDIR /workspace
USER root

CMD ["megahit", "--version"]
