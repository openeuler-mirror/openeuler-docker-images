ARG BASE=openeuler/openeuler:24.03-lts-sp4

FROM ${BASE} AS builder

ARG VERSION=2.31

RUN dnf install -y \
        gcc make \
        zlib-devel \
        curl tar gzip && \
    dnf clean all

RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 --max-time 300 \
        -o /tmp/minimap2.tar.gz \
        "https://github.com/lh3/minimap2/archive/refs/tags/v${VERSION}.tar.gz" && \
    mkdir -p /src && \
    tar -xzf /tmp/minimap2.tar.gz -C /src --strip-components=1 && \
    rm -f /tmp/minimap2.tar.gz && \
    cd /src && \
    if [ "$(uname -m)" = "aarch64" ]; then \
        make -j"$(nproc)" arm_neon=1 aarch64=1; \
    else \
        make -j"$(nproc)"; \
    fi && \
    install -m 0755 minimap2 /usr/local/bin/minimap2 && \
    install -Dm0644 LICENSE.txt /usr/local/share/minimap2/LICENSE.txt

FROM ${BASE}

COPY --from=builder /usr/local/bin/minimap2 /usr/local/bin/minimap2
COPY --from=builder /usr/local/share/minimap2/LICENSE.txt /usr/local/share/minimap2/LICENSE.txt

RUN minimap2 --version

WORKDIR /workspace

USER root

CMD ["/bin/bash"]
