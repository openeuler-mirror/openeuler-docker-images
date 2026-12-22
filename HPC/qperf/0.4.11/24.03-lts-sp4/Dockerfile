ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=0.4.11

RUN dnf install -y qperf-${VERSION} && \
    dnf clean all && \
    rm -rf /var/cache/dnf && \
    mkdir -p /staging/usr/bin /staging/usr/share/licenses/qperf && \
    install -m 0755 /usr/bin/qperf /staging/usr/bin/qperf && \
    cp -a /usr/share/licenses/qperf/COPYING /staging/usr/share/licenses/qperf/COPYING

FROM ${BASE}

RUN dnf install -y \
      libibverbs librdmacm && \
    dnf clean all && \
    rm -rf /var/cache/dnf

COPY --from=builder /staging/ /

USER root

WORKDIR /workspace

CMD ["/bin/bash"]
