ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=2.4.9

RUN dnf install -y \
      gcc gcc-c++ make \
    && dnf clean all \
    && rm -rf /var/cache/dnf

WORKDIR /opt

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o fcgi-${VERSION}.tar.gz \
      https://github.com/FastCGI-Archives/fcgi2/releases/download/${VERSION}/fcgi-${VERSION}.tar.gz \
    && echo "3622d4de36dcf4f999496716d55067a4d02152b90e18e327b92f1c2698e7792b  fcgi-${VERSION}.tar.gz" | sha256sum -c - \
    && tar -zxf fcgi-${VERSION}.tar.gz \
    && rm fcgi-${VERSION}.tar.gz

WORKDIR /opt/fcgi-${VERSION}

RUN ./configure --prefix=/usr/local \
    && make -j$(nproc) \
    && make install \
    && mkdir -p /usr/local/share/licenses/fcgi \
    && cp LICENSE /usr/local/share/licenses/fcgi/LICENSE

FROM ${BASE}

ARG VERSION=2.4.9

RUN dnf install -y \
      gcc gcc-c++ make pkgconf \
    && dnf clean all \
    && rm -rf /var/cache/dnf

COPY --from=builder /usr/local/ /usr/local/

RUN printf '/usr/local/lib\n/usr/local/lib64\n' > /etc/ld.so.conf.d/fcgi.conf \
    && ldconfig

ENV LD_LIBRARY_PATH=/usr/local/lib
ENV PKG_CONFIG_PATH=/usr/local/lib/pkgconfig
ENV VERSION=${VERSION}

USER root

CMD ["bash"]
