ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=df38c01

RUN dnf install -y git gcc make && dnf clean all

WORKDIR /opt
RUN git clone https://github.com/diegocaro/compression.git /opt/compression && \
    cd /opt/compression && \
    git checkout ${VERSION} && \
    make CFLAGS="-Wall -O3" && \
    cp howtouse /usr/local/bin/howtouse

WORKDIR /opt/compression
CMD ["/bin/bash"]
