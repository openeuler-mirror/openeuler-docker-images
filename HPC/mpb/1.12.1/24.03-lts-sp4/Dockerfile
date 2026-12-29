ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=1.12.1
ARG LIBCTL_VERSION=4.7.2

RUN dnf install -y \
      gcc gcc-gfortran make \
      guile guile-devel pkgconf \
      fftw-devel \
      openblas-devel \
      hdf5-devel zlib-devel \
      curl tar gzip && \
    dnf clean all && rm -rf /var/cache/dnf

RUN printf '%s\n' \
      '#!/bin/sh' \
      'case "$1" in' \
      '  compile) exec pkg-config --cflags guile-2.2 ;;' \
      '  link) exec pkg-config --libs guile-2.2 ;;' \
      '  info) shift; if [ "$1" = guileversion ]; then exec pkg-config --modversion guile-2.2; else exec pkg-config --variable="$1" guile-2.2; fi ;;' \
      '  --version) exec pkg-config --modversion guile-2.2 ;;' \
      '  *) exit 1 ;;' \
      'esac' > /tmp/guile-config && \
    chmod +x /tmp/guile-config

RUN curl -fSL --connect-timeout 30 --retry 3 -o /tmp/libctl.tar.gz \
      https://github.com/NanoComp/libctl/releases/download/v${LIBCTL_VERSION}/libctl-${LIBCTL_VERSION}.tar.gz && \
    echo "8a03ae49a012ac081d2f37b1e26ffda74fd03b1e1fcc65633bd7d8a1be440e55  /tmp/libctl.tar.gz" | sha256sum -c - && \
    tar -xzf /tmp/libctl.tar.gz -C /tmp && \
    cd /tmp/libctl-${LIBCTL_VERSION} && \
    GUILE_CONFIG=/tmp/guile-config ./configure --prefix=/usr/local --disable-shared --without-python && \
    make -j"$(nproc)" && \
    make install && \
    rm -rf /tmp/libctl.tar.gz /tmp/libctl-${LIBCTL_VERSION}

RUN curl -fSL --connect-timeout 30 --retry 3 -o /tmp/mpb.tar.gz \
      https://github.com/NanoComp/mpb/releases/download/v${VERSION}/mpb-${VERSION}.tar.gz && \
    echo "1e8b7eaaca7e774ff4696887db1342004ed803354ed4bdfa08d3ced1aa53a678  /tmp/mpb.tar.gz" | sha256sum -c - && \
    tar -xzf /tmp/mpb.tar.gz -C /tmp && \
    cd /tmp/mpb-${VERSION} && \
    GUILE_CONFIG=/tmp/guile-config ./configure --prefix=/usr/local \
      --with-libctl=/usr/local/share/libctl \
      --with-blas=openblas \
      --with-lapack=openblas \
      GEN_CTL_IO=/usr/local/bin/gen-ctl-io \
      F77=gfortran \
      CPPFLAGS="-I/usr/local/include" \
      LDFLAGS="-L/usr/local/lib" && \
    make -j"$(nproc)" && \
    make install && \
    ldconfig && \
    rm -rf /tmp/mpb.tar.gz /tmp/mpb-${VERSION} /tmp/guile-config

FROM ${BASE}

RUN dnf install -y \
      guile \
      fftw-libs \
      openblas \
      hdf5 \
      zlib \
      libgfortran && \
    dnf clean all && rm -rf /var/cache/dnf

COPY --from=builder /usr/local /usr/local

ENV PATH=/usr/local/bin:${PATH}
ENV LD_LIBRARY_PATH=/usr/local/lib:${LD_LIBRARY_PATH}

RUN ldconfig

WORKDIR /workspace
USER root
CMD ["/bin/bash"]
