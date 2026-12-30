ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=3.2.1
ARG OPENBABEL_TAG=openbabel-3-2-1
ARG MAEPARSER_VERSION=v1.3.3
ARG COORDGEN_VERSION=d20e735d96480385b2e257522288004038a08cc9

RUN dnf install -y \
      gcc gcc-c++ make cmake perl \
      curl tar \
      boost-devel eigen3-devel libxml2-devel zlib-devel \
      rapidjson-devel cairo-devel && \
    dnf clean all && \
    rm -rf /var/cache/dnf

RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o /tmp/openbabel-${VERSION}.tar.gz \
      https://github.com/openbabel/openbabel/archive/refs/tags/${OPENBABEL_TAG}.tar.gz && \
    mkdir -p /build/openbabel && \
    tar -xzf /tmp/openbabel-${VERSION}.tar.gz -C /build/openbabel --strip-components=1 && \
    rm -f /tmp/openbabel-${VERSION}.tar.gz

RUN mkdir -p /build/openbabel/external/maeparser-${MAEPARSER_VERSION}/maeparser && \
    curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o /tmp/maeparser-${MAEPARSER_VERSION}.tar.gz \
      https://github.com/schrodinger/maeparser/archive/${MAEPARSER_VERSION}.tar.gz && \
    tar -xzf /tmp/maeparser-${MAEPARSER_VERSION}.tar.gz \
      -C /build/openbabel/external/maeparser-${MAEPARSER_VERSION}/maeparser --strip-components=1 && \
    rm -f /tmp/maeparser-${MAEPARSER_VERSION}.tar.gz && \
    mkdir -p /build/openbabel/external/coordgen-${COORDGEN_VERSION}/coordgen && \
    curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o /tmp/coordgen-${COORDGEN_VERSION}.tar.gz \
      https://github.com/schrodinger/coordgenlibs/archive/${COORDGEN_VERSION}.tar.gz && \
    tar -xzf /tmp/coordgen-${COORDGEN_VERSION}.tar.gz \
      -C /build/openbabel/external/coordgen-${COORDGEN_VERSION}/coordgen --strip-components=1 && \
    rm -f /tmp/coordgen-${COORDGEN_VERSION}.tar.gz

RUN cmake -S /build/openbabel -B /build/openbabel/build \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_INSTALL_PREFIX=/usr/local \
      -DENABLE_TESTS=OFF && \
    cmake --build /build/openbabel/build -j$(nproc) && \
    cmake --install /build/openbabel/build && \
    rm -rf /build/openbabel

FROM ${BASE}

RUN dnf install -y \
      boost libxml2 zlib cairo && \
    dnf clean all && \
    rm -rf /var/cache/dnf

COPY --from=builder /usr/local/ /usr/local/

RUN ldconfig

ENV LD_LIBRARY_PATH=/usr/local/lib:/usr/local/lib64

WORKDIR /workspace

USER root

CMD ["/bin/bash"]
