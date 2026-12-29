ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=0.0.14

RUN dnf install -y \
      gcc gcc-c++ make pkgconf patch && \
    dnf clean all && rm -rf /var/cache/yum

WORKDIR /tmp/build

RUN curl -fSL --connect-timeout 30 --retry 3 -o fastx_toolkit.tar.bz2 \
      https://github.com/agordon/fastx_toolkit/releases/download/${VERSION}/fastx_toolkit-${VERSION}.tar.bz2 && \
    curl -fSL --connect-timeout 30 --retry 3 -o libgtextutils.tar.gz \
      https://github.com/agordon/libgtextutils/releases/download/0.7/libgtextutils-0.7.tar.gz && \
    echo "9e1f00c4c9f286be59ac0e07ddb7504f3b6433c93c5c7941d6e3208306ff5806  fastx_toolkit.tar.bz2" | sha256sum -c - && \
    echo "792e0ea3c96ffe3ad65617a104b7dc50684932bc96d2adab501c952fd65c3e4a  libgtextutils.tar.gz" | sha256sum -c - && \
    tar -xjf fastx_toolkit.tar.bz2 && \
    tar -xzf libgtextutils.tar.gz

COPY libgtextutils-0.7-gcc.patch /tmp/build/

RUN patch -p1 -d libgtextutils-0.7 < /tmp/build/libgtextutils-0.7-gcc.patch && \
    cd libgtextutils-0.7 && \
    ./configure --build=$(uname -m)-unknown-linux-gnu --prefix=/usr --libdir=/usr/lib64 --disable-wall --disable-debug && \
    make -j "$(nproc)" && \
    make install && \
    cd /tmp/build/fastx_toolkit-${VERSION} && \
    PKG_CONFIG_PATH=/usr/lib64/pkgconfig ./configure --build=$(uname -m)-unknown-linux-gnu --prefix=/usr/local --disable-wall --disable-debug && \
    make -j "$(nproc)" && \
    make install

FROM ${BASE}

RUN dnf install -y perl && \
    dnf clean all && rm -rf /var/cache/yum

COPY --from=builder /usr/local/bin/ /usr/local/bin/
COPY --from=builder /usr/lib64/libgtextutils-0.7.so.0.0.0 /usr/lib64/libgtextutils-0.7.so.0

RUN ldconfig

WORKDIR /workspace
USER root
CMD ["/bin/bash"]
