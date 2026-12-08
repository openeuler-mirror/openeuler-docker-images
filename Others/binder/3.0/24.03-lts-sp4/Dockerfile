ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)
ARG VERSION=3.0

RUN dnf install -y \
    keybinder3 \
    keybinder3-devel \
    gcc-c++ \
    make \
    && pkg-config --exists keybinder-${VERSION} \
    && pkg-config --modversion keybinder-${VERSION} \
    && dnf clean all \
    && rm -rf /var/cache/dnf/*

ENV LD_LIBRARY_PATH=/usr/local/lib:$LD_LIBRARY_PATH

CMD ["bash"]
