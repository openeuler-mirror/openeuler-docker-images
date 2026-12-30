ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=2.6.3

RUN dnf install -y \
      gcc make \
      curl tar gzip ca-certificates && \
    dnf clean all && \
    rm -rf /var/cache/dnf

RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o /tmp/prodigal.tar.gz \
      https://github.com/hyattpd/Prodigal/archive/refs/tags/v${VERSION}.tar.gz && \
    mkdir -p /build/prodigal && \
    tar -xzf /tmp/prodigal.tar.gz -C /build/prodigal --strip-components=1 && \
    rm -f /tmp/prodigal.tar.gz

WORKDIR /build/prodigal
RUN make -j$(nproc) && \
    make install

FROM ${BASE}

COPY --from=builder /usr/local/bin/prodigal /usr/local/bin/prodigal

WORKDIR /workspace

USER root

CMD ["/bin/bash"]
