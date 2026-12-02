ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)
ARG VERSION=25.3.4
ARG SHA256=3a0fc6ec070b45ae25dc2ccb5e52fae1d89141f7c39c4a91fe4eaa80dfff9deb

RUN dnf install -y wget dnf-plugins-core xz python3-pyyaml \
    gcc-c++ cmake libglvnd-devel mesa-libGLU-devel libdrm-devel llvm-devel clang-devel \
    mesa-libGLU-devel pkgconfig libdrm-devel libudev-devel bison byacc \
    spirv-tools lua-devel wayland-devel wayland-protocols-devel elfutils-libelf-devel flex \
    libXext-devel libX11-devel libxshmfence-devel \
    libXxf86vm-devel libXrandr-devel \
    meson ninja-build python3-mako \
    && dnf clean all \
    && rm -rf /var/cache/dnf

WORKDIR /opt

RUN wget https://archive.mesa3d.org/mesa-${VERSION}.tar.xz \
    && echo "${SHA256}  mesa-${VERSION}.tar.xz" | sha256sum -c - \
    && tar -xvf mesa-${VERSION}.tar.xz \
    && rm -f mesa-${VERSION}.tar.xz

WORKDIR /opt/mesa-${VERSION}

RUN sed -i '/^source_hash = /a source_fallback_url = https://github.com/mesonbuild/wrapdb/releases/download/wayland-protocols_1.41-1/wayland-protocols-1.41.tar.xz' subprojects/wayland-protocols.wrap \
    && mkdir build \
    && meson setup build \
     -Dcpp_std=gnu++17 \
     -Dandroid-libbacktrace=disabled \
     -Dlibunwind=disabled \
     -Dlmsensors=disabled \
     -Db_ndebug=true \
     -Dplatforms=x11,wayland \
     -Dgallium-drivers="softpipe,llvmpipe,virgl" \
     -Dgallium-va=disabled \
     -Dvulkan-drivers= \
     -Dvulkan-layers=device-select \
     -Dgles1=disabled \
     -Dgles2=enabled \
     -Dopengl=true \
     -Dgbm=enabled \
     -Dvideo-codecs=all_free \
     -Dglx=dri \
     -Degl=enabled \
     -Dglvnd=enabled \
     -Dintel-rt=disabled \
     -Dllvm-orcjit=true \
     -Dmicrosoft-clc=disabled \
     -Dllvm=enabled \
     -Dshared-llvm=enabled \
     -Dvalgrind=disabled \
     -Dbuild-tests=false \
     && meson compile -C build \
     && meson install -C build

CMD ["bash"]
