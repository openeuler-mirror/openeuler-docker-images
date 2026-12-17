ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG TARGETARCH
ARG VERSION=11.2.0

RUN dnf install -y wget git fuse3-devel daxctl-devel \
    keyutils-libs-devel liburing-devel libnfs-devel \
    libcurl-devel libudev-devel ncurses-devel \
    alsa-lib-devel jack-audio-connection-kit-devel \
    gcc-c++ make ninja-build meson pkgconfig glib2-devel \
    libfdt-devel pixman-devel zlib-devel flex bison \
    pulseaudio-libs-devel libaio-devel libcap-ng-devel \
    libiscsi-devel libattr-devel libselinux-devel \
    libseccomp-devel libusbx-devel libzstd-devel \
    openssl-devel libffi-devel bzip2-devel xz-devel \
    sqlite-devel readline-devel expat-devel gdbm-devel \
    && dnf clean all \
    && rm -rf /var/cache/dnf

RUN wget https://www.python.org/ftp/python/3.12.10/Python-3.12.10.tgz \
    && tar xzf Python-3.12.10.tgz \
    && cd Python-3.12.10 \
    && ./configure --prefix=/opt/python3.12 --with-ensurepip=install \
    && make -j$(nproc) \
    && make install \
    && cd /opt \
    && rm -rf Python-3.12.10 Python-3.12.10.tgz

WORKDIR /opt

RUN wget https://github.com/qemu/qemu/archive/refs/tags/v${VERSION}.tar.gz \
    && tar xzf v${VERSION}.tar.gz \
    && rm -f v${VERSION}.tar.gz

WORKDIR /opt/qemu-${VERSION}

RUN ./configure --python=/opt/python3.12/bin/python3 \
    && make -j \
    && make install

CMD sh -c 'exec qemu-system-$(uname -m) --help'
