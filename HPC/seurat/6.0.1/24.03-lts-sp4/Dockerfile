ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM $BASE
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)
ARG VERSION=6.0.1
ARG PBLAT_VERSION=1.1
LABEL org.opencontainers.image.version="${VERSION}"
RUN yum install -y \
        git gcc gcc-c++ make which patch \
        zlib-devel openssl-devel \
        openmpi-devel && \
    yum clean all && rm -rf /var/cache/yum
RUN git clone -b ${PBLAT_VERSION} https://github.com/icebert/pblat-cluster.git /pblat-cluster
WORKDIR /pblat-cluster
COPY aarch64.patch /pblat-cluster/aarch64.patch
RUN patch -p1 -i aarch64.patch && \
    sed -i 's/CFLAGS=-O -Wall/CFLAGS=-O -Wall -fcommon/g' Makefile && \
    make -j $(nproc) && \
    cp pblat-cluster /usr/bin/pblat
ENV PATH=/usr/lib64/openmpi/bin:$PATH
WORKDIR /workspace
CMD ["/bin/bash"]
