ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder
ARG VERSION=4.09.1
RUN dnf install -y \
      gcc make \
      curl tar gzip && \
    dnf clean all && rm -rf /var/cache/dnf
RUN curl -fSL --connect-timeout 15 --retry 3 -o /tmp/trf.tar.gz \
      https://github.com/Benson-Genomics-Lab/TRF/archive/refs/tags/v${VERSION}.tar.gz && \
    mkdir -p /tmp/trf && \
    tar -xzf /tmp/trf.tar.gz -C /tmp/trf --strip-components=1 && \
    rm -f /tmp/trf.tar.gz && \
    cd /tmp/trf && \
    ./configure --prefix=/usr/local && \
    make -j "$(nproc)" && \
    make install

FROM ${BASE}
ARG VERSION=4.09.1
COPY --from=builder /usr/local/bin/trf /usr/local/bin/trf
COPY --from=builder /tmp/trf/COPYING /usr/share/licenses/trf/COPYING
USER root
WORKDIR /workspace
CMD ["/bin/bash"]
