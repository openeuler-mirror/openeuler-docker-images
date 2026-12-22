ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=3.22.2

RUN dnf install -y git make gcc \
    && dnf clean all \
    && rm -rf /var/cache/dnf

RUN git clone -b ${VERSION} --depth 1 https://github.com/esnet/iperf \
    && cd iperf \
    && ./configure --prefix=/usr/local \
    && make -j $(nproc) \
    && make install

CMD ["/usr/local/bin/iperf3", "--help"]
