ARG BASE=openeuler/openeuler:24.03-lts-sp4

FROM ${BASE} AS builder

ARG VERSION=2.5

RUN dnf install -y \
      gcc make patch \
      zlib-devel simde-devel \
      curl tar gzip && \
    dnf clean all

COPY aarch64.patch /tmp/aarch64.patch

RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 --max-time 300 \
      -o /tmp/wtdbg2-${VERSION}.tar.gz \
      "https://github.com/ruanjue/wtdbg2/archive/refs/tags/v${VERSION}.tar.gz" && \
    printf '%s  %s\n' 'a2ffc8503d29f491a9a38ef63230d5b3c96db78377b5d25c91df511d0df06413' /tmp/wtdbg2-${VERSION}.tar.gz | sha256sum -c - && \
    mkdir -p /src && \
    tar -xzf /tmp/wtdbg2-${VERSION}.tar.gz -C /src --strip-components=1 && \
    rm -f /tmp/wtdbg2-${VERSION}.tar.gz && \
    cd /src && \
    if [ "$(uname -m)" = "aarch64" ]; then \
        patch -p1 < /tmp/aarch64.patch; \
    fi && \
    make -j"$(nproc)" && \
    make install && \
    install -Dm0644 LICENSE.txt /usr/local/share/wtdbg2/LICENSE.txt && \
    install -Dm0755 wtdbg2.pl /usr/local/bin/wtdbg2.pl && \
    mkdir -p /usr/local/share/wtdbg2 && \
    cp -r scripts /usr/local/share/wtdbg2/scripts

FROM ${BASE}

RUN dnf install -y \
      zlib \
      perl \
      minimap2 samtools && \
    dnf clean all

COPY --from=builder /usr/local/bin/ /usr/local/bin/
COPY --from=builder /usr/local/share/wtdbg2 /usr/local/share/wtdbg2

RUN wtdbg2 -V

WORKDIR /workspace

USER root

CMD ["/bin/bash"]
