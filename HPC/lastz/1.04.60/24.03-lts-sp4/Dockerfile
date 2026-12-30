ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=1.04.60

RUN dnf install -y \
      gcc make \
      curl tar gzip && \
    dnf clean all

WORKDIR /src

RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o lastz.tar.gz https://github.com/lastz/lastz/archive/refs/tags/${VERSION}.tar.gz && \
    tar -xzf lastz.tar.gz --strip-components=1 && \
    rm -f lastz.tar.gz

RUN make -j "$(nproc)" && \
    make install LASTZ_INSTALL=/usr/local/bin

FROM ${BASE}

COPY --from=builder /usr/local/bin/lastz /usr/local/bin/lastz
COPY --from=builder /usr/local/bin/lastz_D /usr/local/bin/lastz_D

USER root
WORKDIR /workspace
CMD ["/bin/bash"]
