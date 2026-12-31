ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=18.1

RUN dnf install -y \
      gcc gcc-c++ make \
      bison flex texinfo \
      ncurses-devel expat-devel zlib-devel xz-devel \
      gmp-devel mpfr-devel \
      python3-devel \
      curl tar xz \
    && dnf clean all \
    && rm -rf /var/cache/dnf

WORKDIR /opt

RUN curl -fSL --connect-timeout 30 --retry 3 -o gdb-${VERSION}.tar.xz \
      https://ftp.gnu.org/gnu/gdb/gdb-${VERSION}.tar.xz && \
    tar -xJf gdb-${VERSION}.tar.xz && \
    rm -f gdb-${VERSION}.tar.xz

RUN mkdir -p /opt/build && cd /opt/build && \
    ../gdb-${VERSION}/configure \
      --prefix=/usr/local \
      --with-python=/usr/bin/python3 \
      --with-expat \
      --with-lzma \
      --with-system-zlib \
      --disable-werror && \
    make -j"$(nproc)" && \
    make install

FROM ${BASE}

ARG VERSION=18.1

RUN dnf install -y \
      libstdc++ libatomic \
      ncurses-libs expat \
      zlib xz-libs \
      gmp mpfr \
      python3 \
    && dnf clean all \
    && rm -rf /var/cache/dnf

COPY --from=builder /usr/local /usr/local

ENV PATH=/usr/local/bin:${PATH}

WORKDIR /workspace

USER root

CMD ["gdb"]
