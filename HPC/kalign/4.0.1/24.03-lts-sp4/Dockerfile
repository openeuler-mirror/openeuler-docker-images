ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM $BASE
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)
ARG VERSION=4.0.1
ARG TAG=v${VERSION}
RUN yum install -y \
        gcc gcc-c++ make cmake git && \
    yum clean all && rm -rf /var/cache/yum
RUN git clone -b ${TAG} https://github.com/TimoLassmann/kalign.git /opt/kalign && \
    cd /opt/kalign && \
    mkdir build && cd build && \
    cmake -DCMAKE_BUILD_TYPE=Release .. && \
    make -j$(nproc) && \
    make install && \
    rm -rf /opt/kalign/.git /opt/kalign/build
WORKDIR /workspace
CMD ["/bin/bash"]
