ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=10.50

RUN dnf install -y \
      gcc make \
    && dnf clean all \
    && rm -rf /var/cache/dnf

WORKDIR /opt

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o pcre2-${VERSION}.tar.gz \
      https://github.com/PCRE2Project/pcre2/releases/download/pcre2-${VERSION}/pcre2-${VERSION}.tar.gz \
    && echo "6b82c13aec938cc8187e31d067277160ebd2262524c3ecd2dbf392511d623e4d  pcre2-${VERSION}.tar.gz" | sha256sum -c - \
    && tar -zxf pcre2-${VERSION}.tar.gz \
    && rm pcre2-${VERSION}.tar.gz

WORKDIR /opt/pcre2-${VERSION}

RUN ./configure --prefix=/usr/local \
      --enable-pcre2-16 \
      --enable-pcre2-32 \
      --enable-jit=auto \
    && make -j$(nproc) \
    && make install \
    && mkdir -p /usr/local/share/licenses/pcre2 /usr/local/share/pcre2 \
    && cp LICENCE.md /usr/local/share/licenses/pcre2/LICENCE.md \
    && printf '%s\n' "${VERSION}" > /usr/local/share/pcre2/VERSION

FROM ${BASE}

ARG VERSION=10.50

RUN dnf install -y \
      gcc make pkgconf \
    && dnf clean all \
    && rm -rf /var/cache/dnf

COPY --from=builder /usr/local/ /usr/local/

RUN printf '/usr/local/lib\n/usr/local/lib64\n' > /etc/ld.so.conf.d/pcre2.conf \
    && ldconfig

ENV PKG_CONFIG_PATH=/usr/local/lib/pkgconfig
ENV LD_LIBRARY_PATH=/usr/local/lib
ENV VERSION=${VERSION}

USER root

CMD ["bash"]
