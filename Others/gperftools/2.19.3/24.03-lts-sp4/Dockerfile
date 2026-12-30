ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=2.19.3

RUN dnf install -y \
      gcc gcc-c++ make findutils \
      curl \
    && dnf clean all \
    && rm -rf /var/cache/dnf

WORKDIR /opt

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o gperftools-${VERSION}.tar.gz \
      https://github.com/gperftools/gperftools/releases/download/gperftools-${VERSION}/gperftools-${VERSION}.tar.gz \
    && echo "7c8112efa6f7afb51d3ef0f4d5f307f16e8acd670bc63a88abf8260775d3eead  gperftools-${VERSION}.tar.gz" | sha256sum -c - \
    && tar -zxf gperftools-${VERSION}.tar.gz \
    && rm gperftools-${VERSION}.tar.gz

WORKDIR /opt/gperftools-${VERSION}

RUN ./configure --prefix=/usr/local \
    && make -j$(nproc) \
    && make install DESTDIR=/opt/gperftools \
    && mkdir -p /opt/gperftools/usr/local/share/licenses/gperftools \
    && cp COPYING /opt/gperftools/usr/local/share/licenses/gperftools/COPYING

FROM ${BASE}

ARG VERSION=2.19.3

RUN dnf install -y \
      gcc gcc-c++ make pkgconf \
    && dnf clean all \
    && rm -rf /var/cache/dnf

COPY --from=builder /opt/gperftools/usr/local/ /usr/local/

RUN printf '/usr/local/lib64\n/usr/local/lib\n' > /etc/ld.so.conf.d/gperftools.conf \
    && ldconfig

ENV PKG_CONFIG_PATH=/usr/local/lib64/pkgconfig:/usr/local/lib/pkgconfig
ENV LD_LIBRARY_PATH=/usr/local/lib64:/usr/local/lib

USER root

CMD ["bash"]
