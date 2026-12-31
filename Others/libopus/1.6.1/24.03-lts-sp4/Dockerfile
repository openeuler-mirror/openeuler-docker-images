ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=1.6.1

RUN dnf install -y \
      gcc make \
      curl \
    && dnf clean all

WORKDIR /opt

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o opus-${VERSION}.tar.gz \
      https://downloads.xiph.org/releases/opus/opus-${VERSION}.tar.gz \
    && printf '%s  %s\n' "6ffcb593207be92584df15b32466ed64bbec99109f007c82205f0194572411a1" "opus-${VERSION}.tar.gz" | sha256sum -c - \
    && tar -zxf opus-${VERSION}.tar.gz \
    && rm opus-${VERSION}.tar.gz

WORKDIR /opt/opus-${VERSION}

RUN ./configure --prefix=/usr/local --disable-static --disable-doc --disable-extra-programs \
    && make -j$(nproc) \
    && make install DESTDIR=/opt/opus \
    && mkdir -p /opt/opus/usr/local/share/licenses/opus \
    && cp COPYING /opt/opus/usr/local/share/licenses/opus/COPYING

FROM ${BASE}

ARG VERSION=1.6.1

RUN dnf install -y \
      gcc make \
      pkgconf \
    && dnf clean all

COPY --from=builder /opt/opus/usr/local/ /usr/local/

RUN printf '/usr/local/lib\n' > /etc/ld.so.conf.d/opus.conf \
    && ldconfig

ENV PKG_CONFIG_PATH=/usr/local/lib/pkgconfig

USER root

CMD ["bash"]
