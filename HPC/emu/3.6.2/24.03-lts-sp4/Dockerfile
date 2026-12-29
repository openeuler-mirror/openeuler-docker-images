ARG BASE=openeuler/openeuler:24.03-lts-sp4

FROM ${BASE} AS builder

ARG VERSION=3.6.2

RUN dnf install -y \
      curl tar ca-certificates && \
    dnf clean all

RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o /tmp/emu-${VERSION}.tar.gz \
      https://github.com/treangenlab/emu/archive/refs/tags/v${VERSION}.tar.gz && \
    mkdir -p /build/emu && \
    tar -xzf /tmp/emu-${VERSION}.tar.gz -C /build/emu --strip-components=1 && \
    rm -f /tmp/emu-${VERSION}.tar.gz && \
    install -m 0755 /build/emu/emu /usr/local/bin/emu && \
    rm -rf /build/emu

FROM ${BASE}

ARG VERSION=3.6.2

RUN dnf install -y \
      python3 python3-pip \
      python3-numpy python3-pandas \
      minimap2 \
      ca-certificates && \
    dnf clean all && rm -rf /var/cache/dnf

RUN python3 -m pip install --no-cache-dir \
      -i https://pypi.tuna.tsinghua.edu.cn/simple \
      --extra-index-url https://pypi.org/simple \
      pysam==0.24.1 \
      biopython==1.89 \
      flatten-dict==0.6.0

COPY --from=builder /usr/local/bin/emu /usr/local/bin/emu

WORKDIR /workspace

USER root

CMD ["/bin/bash"]
