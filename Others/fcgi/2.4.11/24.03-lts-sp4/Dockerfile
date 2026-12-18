ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=2.4.11

RUN dnf install -y \
      gcc gcc-c++ make \
      autoconf automake libtool m4 \
      curl \
    && dnf clean all \
    && rm -rf /var/cache/dnf

WORKDIR /opt

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o fcgi2-${VERSION}.tar.gz \
      https://github.com/FastCGI-Archives/fcgi2/archive/refs/tags/${VERSION}.tar.gz \
    && echo "2dadc907f5e47ee250d4c62900bd2c42a1e568a99b6afaa7f8a971cd17480a25  fcgi2-${VERSION}.tar.gz" | sha256sum -c - \
    && tar -zxf fcgi2-${VERSION}.tar.gz \
    && rm fcgi2-${VERSION}.tar.gz

WORKDIR /opt/fcgi2-${VERSION}

RUN ./autogen.sh \
    && ./configure --prefix=/usr/local \
    && make -j$(nproc) \
    && make install DESTDIR=/opt/fcgi \
    && mkdir -p /opt/fcgi/usr/local/share/licenses/fcgi \
    && cp LICENSE.md /opt/fcgi/usr/local/share/licenses/fcgi/LICENSE.md

FROM ${BASE}

ARG VERSION=2.4.11

RUN dnf install -y \
      gcc gcc-c++ make \
      pkg-config \
    && dnf clean all \
    && rm -rf /var/cache/dnf

COPY --from=builder /opt/fcgi/usr/local/ /usr/local/

RUN printf '/usr/local/lib\n' > /etc/ld.so.conf.d/fcgi.conf \
    && ldconfig

ENV PKG_CONFIG_PATH=/usr/local/lib/pkgconfig

USER root

CMD ["bash"]
