ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=1.6.0

RUN dnf install -y \
        gcc gcc-c++ make cmake \
        tar bzip2 xz curl \
        zlib-devel bzip2-devel \
        boost-devel libicu-devel libstdc++-static && \
    dnf clean all

RUN curl -fSL --connect-timeout 30 --retry 3 -o /tmp/Python-2.7.18.tar.xz \
        https://www.python.org/ftp/python/2.7.18/Python-2.7.18.tar.xz && \
    echo "fd6cc8ec0a78c44036f825e739f36e5a  /tmp/Python-2.7.18.tar.xz" | md5sum -c - && \
    mkdir -p /tmp/python2-src && \
    tar -xJf /tmp/Python-2.7.18.tar.xz -C /tmp/python2-src --strip-components=1 && \
    cd /tmp/python2-src && \
    ./configure --prefix=/usr/local --without-ensurepip && \
    make -j$(nproc) && \
    make install && \
    ln -sf /usr/local/bin/python2.7 /usr/bin/python2 && \
    rm -rf /tmp/Python-2.7.18.tar.xz /tmp/python2-src

RUN curl -fSL --connect-timeout 30 --retry 3 -o /tmp/manta.tar.bz2 \
        https://github.com/Illumina/manta/releases/download/v${VERSION}/manta-${VERSION}.release_src.tar.bz2 && \
    echo "c846d61b02483265c09d58bd85dacf5326a94f38179b5ae4f70694be96e1368f  /tmp/manta.tar.bz2" | sha256sum -c - && \
    mkdir -p /tmp/manta-src /tmp/manta-build && \
    tar -xjf /tmp/manta.tar.bz2 -C /tmp/manta-src --strip-components=1 && \
    cd /tmp/manta-build && \
    cmake \
        -DCMAKE_BUILD_TYPE=Release \
        -DCMAKE_PARALLEL=$(nproc) \
        -DCMAKE_INSTALL_PREFIX=/opt/manta \
        -DPYTHON_EXECUTABLE=/usr/local/bin/python2.7 \
        /tmp/manta-src && \
    make -j$(nproc) && \
    make install && \
    rm -rf /tmp/manta.tar.bz2 /tmp/manta-src /tmp/manta-build

FROM ${BASE}

ARG VERSION=1.6.0

RUN dnf install -y \
        libicu zlib && \
    dnf clean all

COPY --from=builder /usr/local/bin/python2.7 /usr/local/bin/python2.7
COPY --from=builder /usr/local/lib/python2.7 /usr/local/lib/python2.7
COPY --from=builder /opt/manta /opt/manta

RUN ln -sf /usr/local/bin/python2.7 /usr/local/bin/python2 && \
    ln -sf /usr/local/bin/python2.7 /usr/local/bin/python && \
    ln -sf /usr/local/bin/python2.7 /usr/bin/python2

ENV PATH=/opt/manta/bin:$PATH

WORKDIR /data

USER root
CMD ["/bin/bash"]
