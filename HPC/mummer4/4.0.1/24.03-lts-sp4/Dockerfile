ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM $BASE AS builder
ARG VERSION=4.0.1
RUN dnf install -y \
      gcc gcc-c++ make \
      perl \
      curl tar gzip && \
    dnf clean all && \
    rm -rf /var/cache/dnf
WORKDIR /usr/src
RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o mummer-${VERSION}.tar.gz \
      https://github.com/mummer4/mummer/releases/download/v${VERSION}/mummer-${VERSION}.tar.gz && \
    tar -xzf mummer-${VERSION}.tar.gz && \
    cd mummer-${VERSION} && \
    ./configure --prefix=/usr/local && \
    make -j$(nproc) && \
    make install DESTDIR=/usr/src/inst && \
    rm -rf /usr/src/mummer-${VERSION} /usr/src/mummer-${VERSION}.tar.gz

FROM $BASE
ARG VERSION=4.0.1
RUN dnf install -y \
      perl && \
    dnf clean all && \
    rm -rf /var/cache/dnf
COPY --from=builder /usr/src/inst/ /
RUN ldconfig
WORKDIR /workspace
USER root
CMD ["/bin/bash"]
