ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM $BASE
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)
ARG VERSION=v2.0.0-b.1.5
RUN yum install -y \
        git gcc gcc-c++ make which \
        zlib-devel zstd-devel openblas-devel lapack-devel && \
    yum clean all && rm -rf /var/cache/yum
RUN git clone -b ${VERSION} https://github.com/chrchang/plink-ng.git /plink-ng
RUN ln -sf /usr/include/openblas/* /usr/include/
WORKDIR /plink-ng/2.0/build_dynamic
RUN make -j $(nproc) STATIC_ZSTD= && \
    cp plink2 /usr/bin/
WORKDIR /workspace
CMD ["/bin/bash"]
