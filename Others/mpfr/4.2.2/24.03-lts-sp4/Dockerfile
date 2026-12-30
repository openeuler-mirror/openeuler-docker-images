ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=4.2.2

RUN dnf install -y \
      gcc gcc-c++ make \
      gmp-devel \
      curl xz \
    && dnf clean all

WORKDIR /opt

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o mpfr-${VERSION}.tar.xz \
      https://ftp.gnu.org/gnu/mpfr/mpfr-${VERSION}.tar.xz \
    && echo "b67ba0383ef7e8a8563734e2e889ef5ec3c3b898a01d00fa0a6869ad81c6ce01  mpfr-${VERSION}.tar.xz" | sha256sum -c - \
    && tar -xJf mpfr-${VERSION}.tar.xz \
    && rm mpfr-${VERSION}.tar.xz

WORKDIR /opt/mpfr-${VERSION}

RUN ./configure --prefix=/usr/local \
    && make -j$(nproc) \
    && make install DESTDIR=/opt/mpfr \
    && mkdir -p /opt/mpfr/usr/local/share/licenses/mpfr \
    && cp COPYING COPYING.LESSER /opt/mpfr/usr/local/share/licenses/mpfr/

FROM ${BASE}

ARG VERSION=4.2.2

RUN dnf install -y \
      gcc gcc-c++ make \
      gmp-devel \
      pkgconf \
    && dnf clean all

COPY --from=builder /opt/mpfr/usr/local/ /usr/local/

RUN printf '/usr/local/lib\n' > /etc/ld.so.conf.d/mpfr.conf \
    && ldconfig

ENV PKG_CONFIG_PATH=/usr/local/lib/pkgconfig

USER root

CMD ["bash"]
