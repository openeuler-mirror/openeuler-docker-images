ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS build

ARG VERSION=1.9

RUN dnf install -y \
      gcc make autoconf automake libtool pkgconf \
      openssl-devel numactl-devel libwd \
      curl tar && \
    dnf clean all

WORKDIR /usr/src/uadk_engine

RUN curl -fSL --connect-timeout 30 --retry 3 \
      -o uadk_engine-${VERSION}.tar.gz \
      https://github.com/Linaro/uadk_engine/archive/refs/tags/v${VERSION}.tar.gz && \
    echo "2b35affbd5f697f20bc407ef299fd265f2e4f94466eebd733ac84f2f905890af  uadk_engine-${VERSION}.tar.gz" | sha256sum -c - && \
    tar -xzf uadk_engine-${VERSION}.tar.gz --strip-components=1 && \
    rm -f uadk_engine-${VERSION}.tar.gz && \
    autoreconf -i && \
    ./configure --libdir=/usr/lib64/ossl-modules/ && \
    make -j$(nproc) && \
    make install && \
    install -m755 src/.libs/uadk_provider.so /usr/lib64/ossl-modules/uadk_provider.so && \
    install -Dm644 uadk_provider.cnf /etc/uadk_engine/uadk_provider.cnf

FROM ${BASE}

RUN dnf install -y \
      openssl \
      libwd && \
    dnf clean all

COPY --from=build /usr/lib64/ossl-modules/uadk_provider.so /usr/lib64/ossl-modules/uadk_provider.so
COPY --from=build /etc/uadk_engine/uadk_provider.cnf /etc/uadk_engine/uadk_provider.cnf

USER root

CMD ["/bin/bash"]
