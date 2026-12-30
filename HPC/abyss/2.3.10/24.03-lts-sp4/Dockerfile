ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=2.3.10
ARG SPARSEHASH_VERSION=2.0.4
ARG BTLLIB_VERSION=1.7.5

RUN dnf install -y \
      gcc gcc-c++ make \
      cmake meson ninja-build \
      boost-devel openmpi-devel sqlite-devel \
      curl ca-certificates tar gzip bzip2 xz && \
    dnf clean all

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o /tmp/abyss-${VERSION}.tar.gz \
      https://github.com/BirolLab/abyss/releases/download/${VERSION}/abyss-${VERSION}.tar.gz && \
    printf '%s  %s\n' 'bbe42e00d1ebb53ec6afaad07779baaaee994aa5c65b9a38cf4ad2011bb93c65' /tmp/abyss-${VERSION}.tar.gz | sha256sum -c - && \
    mkdir -p /opt/abyss-src && \
    tar -xzf /tmp/abyss-${VERSION}.tar.gz -C /opt/abyss-src --strip-components=1 && \
    rm -f /tmp/abyss-${VERSION}.tar.gz

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o /tmp/sparsehash-${SPARSEHASH_VERSION}.tar.gz \
      https://github.com/sparsehash/sparsehash/archive/refs/tags/sparsehash-${SPARSEHASH_VERSION}.tar.gz && \
    printf '%s  %s\n' '8cd1a95827dfd8270927894eb77f62b4087735cbede953884647f16c521c7e58' /tmp/sparsehash-${SPARSEHASH_VERSION}.tar.gz | sha256sum -c - && \
    mkdir -p /opt/sparsehash-src && \
    tar -xzf /tmp/sparsehash-${SPARSEHASH_VERSION}.tar.gz -C /opt/sparsehash-src --strip-components=1 && \
    rm -f /tmp/sparsehash-${SPARSEHASH_VERSION}.tar.gz && \
    cd /opt/sparsehash-src && \
    ./configure --prefix=/usr/local && \
    make -j"$(nproc)" && \
    make install

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o /tmp/btllib-${BTLLIB_VERSION}.tar.gz \
      https://github.com/BirolLab/btllib/releases/download/v${BTLLIB_VERSION}/btllib-${BTLLIB_VERSION}.tar.gz && \
    printf '%s  %s\n' '118a9f8d6445a618178bfbec40d121bbe03014e767261522148f642686090c76' /tmp/btllib-${BTLLIB_VERSION}.tar.gz | sha256sum -c - && \
    mkdir -p /opt/btllib-src && \
    tar -xzf /tmp/btllib-${BTLLIB_VERSION}.tar.gz -C /opt/btllib-src --strip-components=1 && \
    rm -f /tmp/btllib-${BTLLIB_VERSION}.tar.gz && \
    cd /opt/btllib-src && \
    meson setup --buildtype release -Db_ndebug=true -Db_coverage=false -Dwerror=false --prefix=/usr/local /tmp/btllib-build && \
    ninja -C /tmp/btllib-build install

RUN cd /opt/abyss-src && \
    ./configure \
      --prefix=/opt/abyss \
      --with-sparsehash=/usr/local \
      --with-btllib=/usr/local \
      --disable-werror \
      CC=mpicc CXX=mpicxx && \
    make -j"$(nproc)" && \
    make install

FROM ${BASE}

ARG VERSION=2.3.10

RUN dnf install -y \
      make perl bc hostname \
      openmpi sqlite xz && \
    dnf clean all

COPY --from=builder /opt/abyss /opt/abyss

ENV PATH=/opt/abyss/bin:${PATH} \
    VERSION=${VERSION}

WORKDIR /workspace

USER root

CMD ["/bin/bash"]
