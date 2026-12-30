ARG BASE=openeuler/openeuler:24.03-lts-sp4

FROM ${BASE} AS builder

ARG VERSION=0.6.5

RUN dnf install -y \
        gcc make \
        zlib-devel \
        curl tar gzip && \
    dnf clean all

RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 --max-time 300 \
        -o /tmp/psmc.tar.gz \
        "https://github.com/lh3/psmc/archive/refs/tags/${VERSION}.tar.gz" && \
    mkdir -p /src && \
    tar -xzf /tmp/psmc.tar.gz -C /src --strip-components=1 && \
    rm -f /tmp/psmc.tar.gz && \
    cd /src && \
    make -j"$(nproc)" && \
    (cd utils && make -j"$(nproc)") && \
    mkdir -p /usr/local/psmc/bin && \
    install -m 0755 psmc /usr/local/psmc/bin/psmc && \
    install -m 0755 utils/fq2psmcfa utils/splitfa utils/cntcpg utils/calD utils/mutDiff /usr/local/psmc/bin/ && \
    install -Dm0644 LICENSE.txt /usr/local/share/psmc/LICENSE.txt

FROM ${BASE}

COPY --from=builder /usr/local/psmc/bin /usr/local/psmc/bin
COPY --from=builder /usr/local/share/psmc/LICENSE.txt /usr/local/share/psmc/LICENSE.txt

ENV PATH=/usr/local/psmc/bin:$PATH

WORKDIR /workspace

USER root

CMD ["/bin/bash"]
