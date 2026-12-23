ARG BASE=openeuler/openeuler:24.03-lts-sp4
ARG VERSION=3.15.3

FROM ${BASE} AS builder
ARG VERSION
RUN dnf install -y \
      gcc gcc-c++ make curl \
      zlib-devel bzip2-devel xz-devel \
      openssl-devel libffi-devel expat-devel \
      ncurses-devel readline-devel sqlite-devel tk-devel \
      gdbm-devel libpcap-devel libev-devel \
      systemtap-sdt-devel && \
    dnf clean all

RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o /tmp/Python-${VERSION}.tar.gz \
      "https://github.com/python/cpython/archive/refs/tags/v${VERSION}.tar.gz" && \
    tar -xzf /tmp/Python-${VERSION}.tar.gz -C /tmp && \
    cd /tmp/cpython-${VERSION} && \
    ./configure --prefix=/usr/local/python${VERSION} --enable-shared LDFLAGS="-Wl,-rpath /usr/local/python${VERSION}/lib" && \
    make -j "$(nproc)" && \
    make altinstall && \
    rm -rf /tmp/*

FROM ${BASE}
ARG VERSION
RUN dnf install -y \
      ca-certificates \
      bzip2-libs expat gdbm-libs libev libffi libpcap \
      ncurses-libs openssl-libs readline sqlite-libs tk xz-libs zlib && \
    dnf clean all

COPY --from=builder /usr/local/python${VERSION} /usr/local/python${VERSION}

RUN VERSION_SHORT=$(echo "${VERSION}" | cut -d. -f1,2) && \
    ln -sf /usr/local/python${VERSION}/bin/python${VERSION_SHORT} /usr/local/python${VERSION}/bin/python3 && \
    ln -sf /usr/local/python${VERSION}/bin/pip${VERSION_SHORT} /usr/local/python${VERSION}/bin/pip3 && \
    ln -sf /usr/local/python${VERSION}/bin/python3 /usr/local/python${VERSION}/bin/python && \
    ln -sf /usr/local/python${VERSION}/bin/pip3 /usr/local/python${VERSION}/bin/pip

ENV PATH=/usr/local/python${VERSION}/bin:${PATH}
USER root
