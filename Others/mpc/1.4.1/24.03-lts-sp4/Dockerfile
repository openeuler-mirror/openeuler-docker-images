ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=1.4.1

RUN dnf install -y \
      gcc make \
      curl xz \
      gmp-devel mpfr-devel \
    && dnf clean all \
    && rm -rf /var/cache/dnf

WORKDIR /opt

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o mpc-${VERSION}.tar.xz \
      https://ftp.gnu.org/gnu/mpc/mpc-${VERSION}.tar.xz \
    && echo "91204cd32f164bd3b7c992d4a6a8ce6519511aadab30f78b6982d0bf8d73e931  mpc-${VERSION}.tar.xz" | sha256sum -c - \
    && tar -xJf mpc-${VERSION}.tar.xz \
    && rm mpc-${VERSION}.tar.xz

WORKDIR /opt/mpc-${VERSION}

RUN ./configure --prefix=/usr/local \
    && make -j$(nproc) \
    && make install DESTDIR=/opt/mpc \
    && mkdir -p /opt/mpc/usr/local/share/licenses/mpc \
    && cp COPYING.LESSER /opt/mpc/usr/local/share/licenses/mpc/COPYING.LESSER

FROM ${BASE}

ARG VERSION=1.4.1

RUN dnf install -y \
      gcc gcc-c++ make \
      pkgconf \
      gmp-devel mpfr-devel \
    && dnf clean all \
    && rm -rf /var/cache/dnf

COPY --from=builder /opt/mpc/usr/local/ /usr/local/

RUN printf '/usr/local/lib\n' > /etc/ld.so.conf.d/mpc.conf \
    && ldconfig

ENV PKG_CONFIG_PATH=/usr/local/lib/pkgconfig

USER root

CMD ["bash"]
