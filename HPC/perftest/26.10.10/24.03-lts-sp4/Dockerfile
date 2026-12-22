ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=26.10.10

RUN dnf install -y \
      gcc gcc-c++ make libtool \
      rdma-core-devel pciutils-devel \
      curl tar gzip && \
    dnf clean all

WORKDIR /build

RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o perftest-${VERSION}.tar.gz \
      https://github.com/linux-rdma/perftest/releases/download/${VERSION}/perftest-${VERSION}.tar.gz && \
    echo "4eca6d3e12f7d96ab0887e7a45042dd2a2e97bb134e80d52bf98c69146e6fa9c  perftest-${VERSION}.tar.gz" | sha256sum -c - && \
    tar -xzf perftest-${VERSION}.tar.gz --strip-components=1 && \
    rm -f perftest-${VERSION}.tar.gz

RUN ./configure --prefix=/usr && \
    make -j"$(nproc)" && \
    make DESTDIR=/install install

FROM ${BASE}

ARG VERSION=26.10.10

LABEL author="openEuler CloudNative SIG" description="Perftest InfiniBand/RoCE verbs performance tests"

RUN dnf install -y \
      libibverbs librdmacm libibumad \
      pciutils && \
    dnf clean all

COPY --from=builder /install/usr /usr

WORKDIR /workspace

USER root

CMD ["/bin/bash"]
