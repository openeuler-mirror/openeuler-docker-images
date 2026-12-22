ARG BASE=openeuler/openeuler:24.03-lts-sp4

FROM ${BASE} AS builder
ARG VERSION=2.0.1

RUN dnf install -y \
      gcc gcc-c++ make cmake \
    && dnf clean all \
    && rm -rf /var/cache/dnf

WORKDIR /opt

RUN curl -fSL --connect-timeout 30 --retry 3 \
      -o yalantinglibs.tar.gz \
      https://github.com/alibaba/yalantinglibs/archive/refs/tags/lts${VERSION}.tar.gz && \
    mkdir -p yalantinglibs && \
    tar -xzf yalantinglibs.tar.gz --strip-components=1 -C yalantinglibs && \
    rm -f yalantinglibs.tar.gz

WORKDIR /opt/yalantinglibs

RUN cmake -S . -B build \
      -DCMAKE_INSTALL_PREFIX=/usr/local \
      -DENABLE_CPP_20=ON \
      -DBUILD_EXAMPLES=OFF \
      -DBUILD_BENCHMARK=OFF \
      -DBUILD_UNIT_TESTS=OFF \
      -DGENERATE_BENCHMARK_DATA=OFF && \
    cmake --build build --target install && \
    mkdir -p /usr/local/share/licenses/yalantinglibs && \
    cp LICENSE NOTICE /usr/local/share/licenses/yalantinglibs/

FROM ${BASE}
ARG VERSION=2.0.1

RUN dnf install -y \
      gcc gcc-c++ make cmake \
    && dnf clean all \
    && rm -rf /var/cache/dnf

COPY --from=builder /usr/local/ /usr/local/

ENV VERSION=${VERSION}

USER root

CMD ["bash"]
