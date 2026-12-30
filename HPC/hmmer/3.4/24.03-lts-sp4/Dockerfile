ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder
ARG VERSION=3.4
ARG EASEL_VERSION=0.49
RUN dnf install -y \
      gcc gcc-c++ make autoconf \
      git \
      m4 perl \
      findutils && \
    dnf clean all
RUN for i in 1 2 3; do \
      git -c http.lowSpeedLimit=1000 -c http.lowSpeedTime=30 clone --depth 1 --branch hmmer-${VERSION} https://github.com/EddyRivasLab/hmmer.git /opt/hmmer && break; \
      rm -rf /opt/hmmer; sleep 5; \
    done && \
    for i in 1 2 3; do \
      git -c http.lowSpeedLimit=1000 -c http.lowSpeedTime=30 clone --depth 1 --branch easel-${EASEL_VERSION} https://github.com/EddyRivasLab/easel.git /opt/hmmer/easel && break; \
      rm -rf /opt/hmmer/easel; sleep 5; \
    done && \
    test -d /opt/hmmer/.git && test -d /opt/hmmer/easel/.git && \
    cd /opt/hmmer && \
    ln -sf easel/aclocal.m4 aclocal.m4 && \
    autoconf && \
    ./configure --prefix=/usr/local && \
    make -j$(nproc) && \
    make install
FROM ${BASE}
COPY --from=builder /usr/local/bin /usr/local/bin
WORKDIR /workspace
CMD ["/bin/bash"]
