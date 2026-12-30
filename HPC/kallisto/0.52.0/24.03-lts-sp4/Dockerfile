ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder
ARG VERSION=0.52.0
RUN dnf install -y \
      gcc gcc-c++ make cmake \
      zlib-devel \
      curl ca-certificates tar && \
    dnf clean all && \
    rm -rf /var/cache/dnf
RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 --max-time 600 \
      -o /tmp/kallisto-${VERSION}.tar.gz \
      https://github.com/pachterlab/kallisto/archive/refs/tags/v${VERSION}.tar.gz && \
    mkdir -p /usr/src/kallisto && \
    tar -xzf /tmp/kallisto-${VERSION}.tar.gz --strip-components=1 -C /usr/src/kallisto && \
    rm -f /tmp/kallisto-${VERSION}.tar.gz && \
    cmake -S /usr/src/kallisto -B /usr/src/kallisto/build -DCMAKE_BUILD_TYPE=Release && \
    cmake --build /usr/src/kallisto/build --target bifrost -j$(nproc) && \
    cmake --build /usr/src/kallisto/build -j$(nproc) && \
    cmake --install /usr/src/kallisto/build && \
    install -Dm0644 /usr/src/kallisto/license.txt /usr/share/licenses/kallisto/LICENSE

FROM ${BASE}
RUN dnf install -y \
      zlib libstdc++ && \
    dnf clean all && \
    rm -rf /var/cache/dnf
COPY --from=builder /usr/local/bin/kallisto /usr/local/bin/kallisto
COPY --from=builder /usr/share/licenses/kallisto /usr/share/licenses/kallisto
RUN kallisto version
WORKDIR /workspace
USER root
CMD ["/bin/bash"]
