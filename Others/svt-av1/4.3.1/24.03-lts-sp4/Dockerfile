ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=4.3.1

RUN dnf install -y \
      gcc gcc-c++ make cmake \
      && if [ "$(uname -m)" = "x86_64" ]; then dnf install -y nasm; fi \
      && dnf clean all

WORKDIR /opt

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o svt-av1.tar.gz \
      https://github.com/AOMediaCodec/SVT-AV1/archive/refs/tags/v${VERSION}.tar.gz \
    && echo "ad94f481cb74821af183f37f4533fc52324b76ffbd98ec7723e282bab0cf9fc4  svt-av1.tar.gz" | sha256sum -c - \
    && tar -zxf svt-av1.tar.gz --strip-components=1 \
    && rm -f svt-av1.tar.gz

RUN cmake -S . -B build \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_INSTALL_PREFIX=/usr/local \
      -DBUILD_SHARED_LIBS=ON \
      -DBUILD_TESTING=OFF \
      -DBUILD_APPS=ON \
    && cmake --build build -j$(nproc) \
    && DESTDIR=/opt/svt-av1-root cmake --install build

FROM ${BASE}

COPY --from=builder /opt/svt-av1-root/usr/local/ /usr/local/

RUN printf '/usr/local/lib\n/usr/local/lib64\n' > /etc/ld.so.conf.d/svt-av1.conf \
    && ldconfig

WORKDIR /workspace

USER root

CMD ["SvtAv1EncApp", "--help"]
