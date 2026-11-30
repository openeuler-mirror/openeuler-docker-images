ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG TARGETARCH
ARG VERSION=11.1.4

RUN dnf install -y wget git fuse3-devel daxctl-devel \
    keyutils-libs-devel liburing-devel libnfs-devel \
    libcurl-devel libudev-devel ncurses-devel \
    alsa-lib-devel jack-audio-connection-kit-devel \
    gcc-c++ make ninja-build meson pkgconfig glib2-devel \
    libfdt-devel pixman-devel zlib-devel flex bison \
    pulseaudio-libs-devel libaio-devel libcap-ng-devel \
    libiscsi-devel libattr-devel libselinux-devel \
    libseccomp-devel libusbx-devel libzstd-devel \
    && dnf clean all \
    && rm -rf /var/cache/dnf

WORKDIR /opt

RUN wget https://github.com/qemu/qemu/archive/refs/tags/v${VERSION}.tar.gz \
    && tar xzf v${VERSION}.tar.gz \
    && rm -f v${VERSION}.tar.gz

WORKDIR /opt/qemu-${VERSION}

RUN ./configure \
    && make -j \
    && make install

CMD sh -c 'exec qemu-system-$(uname -m) --help'
