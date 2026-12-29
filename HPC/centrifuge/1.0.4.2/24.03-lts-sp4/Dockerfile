ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=1.0.4.2

RUN dnf install -y \
      gcc gcc-c++ make \
      patch curl tar gzip && \
    dnf clean all

WORKDIR /build

COPY aarch64.patch /build/aarch64.patch

RUN curl -fSL --connect-timeout 30 --retry 3 -o centrifuge.tar.gz \
      https://github.com/DaehwanKimLab/centrifuge/archive/refs/tags/v${VERSION}.tar.gz && \
    tar -xzf centrifuge.tar.gz --strip-components=1 && \
    rm -f centrifuge.tar.gz && \
    patch -p1 < /build/aarch64.patch && \
    make -j"$(nproc)" VERSION=${VERSION} CXX="g++ -fsigned-char" && \
    make install prefix=/usr/local VERSION=${VERSION} CXX="g++ -fsigned-char"

FROM ${BASE}

ARG VERSION=1.0.4.2

RUN dnf install -y \
      perl python3 \
      gzip && \
    dnf clean all

COPY --from=builder /usr/local/bin /usr/local/bin
COPY --from=builder /usr/local/share/centrifuge /usr/local/share/centrifuge

RUN ln -sf /usr/bin/python3 /usr/local/bin/python

ENV PATH=/usr/local/bin:$PATH
WORKDIR /workspace
USER root
CMD ["/bin/bash"]
