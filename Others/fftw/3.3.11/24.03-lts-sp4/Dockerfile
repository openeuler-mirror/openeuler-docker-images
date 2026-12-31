ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=3.3.11

RUN dnf install -y \
      gcc make \
      curl \
    && dnf clean all \
    && rm -rf /var/cache/dnf

WORKDIR /opt

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o fftw-${VERSION}.tar.gz https://fftw.org/fftw-${VERSION}.tar.gz \
    && echo "40ec8d0447d03b8f01f8c90aa77bd16f  fftw-${VERSION}.tar.gz" | md5sum -c - \
    && tar -xzf fftw-${VERSION}.tar.gz \
    && cd fftw-${VERSION} \
    && ./configure --prefix=/usr/local --enable-shared \
    && make -j$(nproc) \
    && make install \
    && mkdir -p /usr/local/share/licenses/fftw \
    && cp COPYING COPYRIGHT /usr/local/share/licenses/fftw/ \
    && rm -rf /opt/fftw-${VERSION} /opt/fftw-${VERSION}.tar.gz

FROM ${BASE}

ARG VERSION=3.3.11

RUN dnf install -y \
      gcc gcc-c++ make \
    && dnf clean all \
    && rm -rf /var/cache/dnf

COPY --from=builder /usr/local/ /usr/local/

RUN printf '/usr/local/lib64\n/usr/local/lib\n' > /etc/ld.so.conf.d/fftw.conf \
    && ldconfig \
    && mkdir -p /usr/local/share/fftw \
    && printf '%s\n' "${VERSION}" > /usr/local/share/fftw/VERSION

USER root

CMD ["bash"]
