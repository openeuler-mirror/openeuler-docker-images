ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=27.0.0

RUN yum install -y git gcc gcc-c++ make cmake wget && \
    yum clean all

RUN git clone -b maint-${VERSION} https://github.com/apache/arrow.git && \
    mkdir -p /arrow/cpp/release && \
    cd /arrow/cpp/release && \
    cmake .. && \
    make -j$(nproc) \
    && make install DESTDIR=/usr/local \
    && rm -rf /arrow

WORKDIR /usr/local
CMD ["/bin/bash"]
