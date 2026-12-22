ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=1.12.5
ARG GPG_ERROR_VERSION=1.62

RUN dnf install -y \
      gcc gcc-c++ make \
      curl \
    && dnf clean all \
    && rm -rf /var/cache/dnf

ENV PKG_CONFIG_PATH=/usr/local/lib/pkgconfig
ENV LD_LIBRARY_PATH=/usr/local/lib

WORKDIR /opt

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o libgpg-error-${GPG_ERROR_VERSION}.tar.gz \
      https://gnupg.org/ftp/gcrypt/libgpg-error/libgpg-error-${GPG_ERROR_VERSION}.tar.gz \
    && echo "bc323bc5634010a31b61b389e28da69425407eb22391f406e9de940769deeec1  libgpg-error-${GPG_ERROR_VERSION}.tar.gz" | sha256sum -c - \
    && tar -xzf libgpg-error-${GPG_ERROR_VERSION}.tar.gz \
    && rm libgpg-error-${GPG_ERROR_VERSION}.tar.gz \
    && cd libgpg-error-${GPG_ERROR_VERSION} \
    && ./configure --prefix=/usr/local --disable-doc \
    && make -j$(nproc) \
    && make install \
    && mkdir -p /usr/local/share/licenses/libgpg-error \
    && cp COPYING COPYING.LIB /usr/local/share/licenses/libgpg-error/ \
    && cd .. \
    && rm -rf libgpg-error-${GPG_ERROR_VERSION}

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o libgcrypt-${VERSION}.tar.gz \
      https://gnupg.org/ftp/gcrypt/libgcrypt/libgcrypt-${VERSION}.tar.gz \
    && echo "1a9af7c568e18f4f46df3b3888feb39fc9cc9ecd9d69e37125070cdf127b8168  libgcrypt-${VERSION}.tar.gz" | sha256sum -c - \
    && tar -xzf libgcrypt-${VERSION}.tar.gz \
    && rm libgcrypt-${VERSION}.tar.gz \
    && cd libgcrypt-${VERSION} \
    && ./configure --prefix=/usr/local --disable-doc \
    && make -j$(nproc) \
    && make install \
    && mkdir -p /usr/local/share/licenses/libgcrypt \
    && cp COPYING COPYING.LIB LICENSES /usr/local/share/licenses/libgcrypt/ \
    && cd .. \
    && rm -rf libgcrypt-${VERSION}

FROM ${BASE}

ARG VERSION=1.12.5

RUN dnf install -y \
      gcc make \
      pkgconf \
    && dnf clean all \
    && rm -rf /var/cache/dnf

COPY --from=builder /usr/local/ /usr/local/

RUN printf '/usr/local/lib\n' > /etc/ld.so.conf.d/libgcrypt.conf \
    && ldconfig

ENV PKG_CONFIG_PATH=/usr/local/lib/pkgconfig
ENV LD_LIBRARY_PATH=/usr/local/lib

USER root

CMD ["bash"]
