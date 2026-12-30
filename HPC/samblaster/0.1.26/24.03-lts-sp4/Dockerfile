ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=0.1.26

RUN dnf install -y \
      gcc gcc-c++ make \
      curl ca-certificates tar gzip && \
    dnf clean all && \
    rm -rf /var/cache/dnf

RUN curl -fSL --connect-timeout 30 --max-time 300 --retry 3 --retry-delay 5 \
      -o /tmp/samblaster-${VERSION}.tar.gz \
      https://github.com/GregoryFaust/samblaster/archive/refs/tags/v.${VERSION}.tar.gz && \
    mkdir -p /build/samblaster && \
    tar -xzf /tmp/samblaster-${VERSION}.tar.gz --strip-components=1 -C /build/samblaster && \
    rm -f /tmp/samblaster-${VERSION}.tar.gz && \
    make -C /build/samblaster -j"$(nproc)" && \
    install -m 0755 /build/samblaster/samblaster /usr/local/bin/samblaster && \
    install -Dm0644 /build/samblaster/LICENSE.txt /usr/local/share/licenses/samblaster/LICENSE.txt && \
    rm -rf /build/samblaster

FROM ${BASE}

RUN dnf install -y libstdc++ && \
    dnf clean all && \
    rm -rf /var/cache/dnf

COPY --from=builder /usr/local/bin/samblaster /usr/local/bin/samblaster
COPY --from=builder /usr/local/share/licenses/samblaster/LICENSE.txt /usr/local/share/licenses/samblaster/LICENSE.txt

RUN samblaster --version

WORKDIR /workspace

USER root

CMD ["/bin/bash"]
