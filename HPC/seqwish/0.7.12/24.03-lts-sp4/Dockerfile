ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=0.7.12

RUN dnf install -y \
      gcc gcc-c++ make \
      rust cargo \
      git \
      zlib-devel \
      curl ca-certificates tar gzip && \
    dnf clean all && \
    rm -rf /var/cache/dnf

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o /tmp/seqwish-${VERSION}.tar.gz \
      https://github.com/pangenome/seqwish/archive/refs/tags/v${VERSION}.tar.gz && \
    mkdir -p /build/seqwish && \
    tar -xzf /tmp/seqwish-${VERSION}.tar.gz --strip-components=1 -C /build/seqwish && \
    rm -f /tmp/seqwish-${VERSION}.tar.gz

WORKDIR /build/seqwish

RUN git init -q && \
    git add -A && \
    git -c user.name=openEuler -c user.email=build@openeuler.org commit -q -m "seqwish ${VERSION}" && \
    git tag v${VERSION} && \
    cargo build --release --locked && \
    install -Dm755 target/release/seqwish /usr/local/bin/seqwish && \
    mkdir -p /usr/local/share/licenses/seqwish && \
    cp LICENSE /usr/local/share/licenses/seqwish/LICENSE

FROM ${BASE}

COPY --from=builder /usr/local/bin/seqwish /usr/local/bin/seqwish
COPY --from=builder /usr/local/share/licenses/seqwish /usr/local/share/licenses/seqwish

ENV PATH=/usr/local/bin:$PATH

WORKDIR /workspace

USER root

CMD ["/bin/bash"]
