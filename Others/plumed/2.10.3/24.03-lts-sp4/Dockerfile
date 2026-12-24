ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=2.10.3

RUN dnf install -y \
      gcc gcc-c++ make patch \
      curl tar gzip \
      gsl-devel fftw-devel openblas-devel zlib-devel && \
    dnf clean all && rm -rf /var/cache/dnf

WORKDIR /opt/plumed

RUN curl -fSL --connect-timeout 30 --max-time 300 --retry 3 --retry-delay 5 \
      -o /tmp/plumed.tar.gz \
      https://github.com/plumed/plumed2/archive/refs/tags/v${VERSION}.tar.gz && \
    tar -xzf /tmp/plumed.tar.gz -C /opt/plumed --strip-components=1 && \
    rm -f /tmp/plumed.tar.gz

RUN ./configure --prefix=/usr/local \
      --enable-modules=all \
      --disable-mpi \
      --disable-python && \
    make -j$(nproc) && \
    make install && \
    install -D -m 0644 /opt/plumed/COPYING.LESSER /usr/local/share/licenses/plumed/COPYING.LESSER

FROM ${BASE}

ARG VERSION=2.10.3

RUN dnf install -y \
      gsl fftw openblas zlib \
      libstdc++ libgomp && \
    dnf clean all && rm -rf /var/cache/dnf

COPY --from=builder /usr/local /usr/local

RUN echo /usr/local/lib > /etc/ld.so.conf.d/plumed.conf && ldconfig

ENV VERSION=${VERSION}

WORKDIR /workspace
USER root

CMD ["plumed", "--help"]
