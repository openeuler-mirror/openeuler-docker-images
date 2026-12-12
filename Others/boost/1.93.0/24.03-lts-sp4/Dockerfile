ARG BASE=openeuler/openeuler:24.03-lts-sp4

FROM ${BASE} AS builder
ARG VERSION=1.93.0

RUN dnf install -y \
        gcc gcc-c++ make \
        zlib-devel bzip2-devel xz-devel && \
    dnf clean all

WORKDIR /opt

RUN curl -fSL --retry 3 --connect-timeout 30 \
        -o boost.tar.gz https://github.com/boostorg/boost/releases/download/boost-${VERSION}/boost-${VERSION}-cmake.tar.gz && \
    echo "6c13d1746f4b84a860f584a525eaaf7a6f12293be674d84df2298f73a26fa47a  boost.tar.gz" | sha256sum -c - && \
    tar -xzf boost.tar.gz && \
    rm boost.tar.gz

WORKDIR /opt/boost-${VERSION}

RUN ./bootstrap.sh --prefix=/usr/local --without-libraries=mpi,python && \
    ./b2 -j"$(nproc)" --layout=system install

FROM ${BASE}
ARG VERSION=1.93.0

RUN dnf install -y \
        gcc gcc-c++ make cmake \
        zlib-devel bzip2-devel xz-devel && \
    dnf clean all

COPY --from=builder /usr/local /usr/local
COPY --from=builder /opt/boost-${VERSION}/LICENSE_1_0.txt /usr/local/share/licenses/boost/LICENSE_1_0.txt

ENV LD_LIBRARY_PATH=/usr/local/lib

USER root

CMD ["bash"]
