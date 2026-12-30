ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=1.4.2

RUN dnf install -y \
      gcc gcc-c++ make cmake pkgconf git \
      libaom-devel libjpeg-turbo-devel libpng-devel zlib-devel \
    && dnf clean all \
    && rm -rf /var/cache/dnf/*

WORKDIR /opt

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o libavif.tar.gz \
      https://github.com/AOMediaCodec/libavif/archive/refs/tags/v${VERSION}.tar.gz \
    && echo "2b645287340ba5a631d268b551dc2d72bd73ac33335962dd36dcdb6d8366921d  libavif.tar.gz" | sha256sum -c - \
    && tar -zxf libavif.tar.gz --strip-components=1 \
    && rm -f libavif.tar.gz

RUN cmake -S . -B build \
      -DCMAKE_BUILD_TYPE=Release \
      -DBUILD_SHARED_LIBS=ON \
      -DAVIF_CODEC_AOM=SYSTEM \
      -DAVIF_LIBYUV=OFF \
      -DAVIF_BUILD_APPS=ON \
      -DCMAKE_INSTALL_PREFIX=/usr/local \
    && cmake --build build --parallel "$(nproc)" \
    && cmake --install build

FROM ${BASE}

RUN dnf install -y libaom libjpeg-turbo libpng \
    && dnf clean all \
    && rm -rf /var/cache/dnf/*

COPY --from=builder /usr/local /usr/local

RUN printf '/usr/local/lib64\n/usr/local/lib\n' > /etc/ld.so.conf.d/libavif.conf \
    && ldconfig

WORKDIR /workspace

USER root

CMD ["avifenc", "--version"]
