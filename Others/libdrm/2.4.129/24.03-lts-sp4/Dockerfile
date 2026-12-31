ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=2.4.129

RUN dnf install -y \
      gcc \
      meson \
      ninja-build \
      pkgconf \
      git \
      libpciaccess-devel && \
    dnf clean all

WORKDIR /opt

RUN for i in 1 2 3; do \
      timeout 600 git -c http.lowSpeedLimit=1000 -c http.lowSpeedTime=60 clone --depth 1 --branch libdrm-${VERSION} https://gitlab.freedesktop.org/mesa/drm.git libdrm-${VERSION} && break; \
      rm -rf libdrm-${VERSION}; \
      [ "${i}" = "3" ] && exit 1; \
      sleep 5; \
    done && \
    cd libdrm-${VERSION} && \
    test "$(git rev-parse HEAD)" = "a8e5e10a873f67f557dc70e5407af4553f35edd9"

WORKDIR /opt/libdrm-${VERSION}

RUN meson setup build \
      --prefix=/usr/local \
      --libdir=lib64 && \
    meson compile -C build && \
    DESTDIR=/opt/libdrm meson install -C build

FROM ${BASE}

ARG VERSION=2.4.129

RUN dnf install -y \
      pkgconf \
      libpciaccess && \
    dnf clean all

COPY --from=builder /opt/libdrm/usr/local/ /usr/local/

RUN printf '/usr/local/lib64\n' > /etc/ld.so.conf.d/libdrm.conf && \
    ldconfig

ENV PKG_CONFIG_PATH=/usr/local/lib64/pkgconfig

USER root

CMD ["bash"]
