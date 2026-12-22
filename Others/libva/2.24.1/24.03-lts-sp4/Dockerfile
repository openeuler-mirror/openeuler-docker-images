ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=2.24.1

RUN dnf install -y \
      gcc \
      meson \
      ninja-build \
      pkgconf \
      bzip2 \
      libdrm-devel \
      wayland-devel && \
    dnf clean all

WORKDIR /opt

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o libva-${VERSION}.tar.bz2 \
      https://github.com/intel/libva/releases/download/${VERSION}/libva-${VERSION}.tar.bz2 && \
    echo "eec6050b52876f229bd35e9df17cd31a06785e18e6f7990c445b584628483d67  libva-${VERSION}.tar.bz2" | sha256sum -c - && \
    tar -xjf libva-${VERSION}.tar.bz2 && \
    rm libva-${VERSION}.tar.bz2

WORKDIR /opt/libva-${VERSION}

RUN meson setup build \
      --prefix=/usr/local \
      --libdir=lib64 && \
    meson compile -C build && \
    DESTDIR=/opt/libva meson install -C build && \
    mkdir -p /opt/libva/usr/local/share/licenses/libva && \
    cp COPYING /opt/libva/usr/local/share/licenses/libva/COPYING

FROM ${BASE}

ARG VERSION=2.24.1

RUN dnf install -y \
      pkgconf \
      libdrm \
      wayland && \
    dnf clean all

COPY --from=builder /opt/libva/usr/local/ /usr/local/

RUN printf '/usr/local/lib64\n' > /etc/ld.so.conf.d/libva.conf && \
    ldconfig

ENV PKG_CONFIG_PATH=/usr/local/lib64/pkgconfig

USER root

CMD ["bash"]
