ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=0.3.0

RUN dnf install -y \
      gcc gcc-c++ make cmake \
      findutils binutils \
    && dnf clean all \
    && rm -rf /var/cache/dnf

WORKDIR /opt

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o openzl-${VERSION}.tar.gz \
      https://github.com/meta/openzl/archive/refs/tags/v${VERSION}.tar.gz \
    && echo "6e105e5c49187ebf63e0bf62fb3ecb22b628248c0bf55bd40ace434721f394f5  openzl-${VERSION}.tar.gz" | sha256sum -c - \
    && tar -zxf openzl-${VERSION}.tar.gz \
    && rm openzl-${VERSION}.tar.gz

WORKDIR /opt/openzl-${VERSION}

RUN mkdir -p deps/zstd deps/lz4 deps/xgboost \
    && curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o /tmp/zstd-1.5.7.tar.gz \
      https://github.com/facebook/zstd/releases/download/v1.5.7/zstd-1.5.7.tar.gz \
    && echo "eb33e51f49a15e023950cd7825ca74a4a2b43db8354825ac24fc1b7ee09e6fa3  /tmp/zstd-1.5.7.tar.gz" | sha256sum -c - \
    && tar -zxf /tmp/zstd-1.5.7.tar.gz -C deps/zstd --strip-components=1 \
    && rm /tmp/zstd-1.5.7.tar.gz \
    && curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o /tmp/lz4-1.10.0.tar.gz \
      https://github.com/lz4/lz4/releases/download/v1.10.0/lz4-1.10.0.tar.gz \
    && echo "537512904744b35e232912055ccf8ec66d768639ff3abe5788d90d792ec5f48b  /tmp/lz4-1.10.0.tar.gz" | sha256sum -c - \
    && tar -zxf /tmp/lz4-1.10.0.tar.gz -C deps/lz4 --strip-components=1 \
    && rm /tmp/lz4-1.10.0.tar.gz \
    && curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o /tmp/xgboost-src-3.1.0.tar.gz \
      https://github.com/dmlc/xgboost/releases/download/v3.1.0/xgboost-src-3.1.0.tar.gz \
    && echo "4c42d35976067270a9255bf9ee290a706917bb3929a60cdd74d4dd3f1a9c86cc  /tmp/xgboost-src-3.1.0.tar.gz" | sha256sum -c - \
    && tar -zxf /tmp/xgboost-src-3.1.0.tar.gz -C deps/xgboost --strip-components=1 \
    && rm /tmp/xgboost-src-3.1.0.tar.gz

RUN make -j$(nproc) libopenzl.a \
    && make -j$(nproc) zli

RUN mkdir -p /opt/openzl/usr/local/bin \
      /opt/openzl/usr/local/lib \
      /opt/openzl/usr/local/include \
      /opt/openzl/usr/local/share/licenses/openzl \
    && cp -L zli /opt/openzl/usr/local/bin/zli \
    && cp -L libopenzl.a /opt/openzl/usr/local/lib/libopenzl.a \
    && cp -r include/openzl /opt/openzl/usr/local/include/ \
    && cp LICENSE /opt/openzl/usr/local/share/licenses/openzl/LICENSE

FROM ${BASE}

ARG VERSION=0.3.0

COPY --from=builder /opt/openzl/usr/local/ /usr/local/

USER root

CMD ["bash"]
