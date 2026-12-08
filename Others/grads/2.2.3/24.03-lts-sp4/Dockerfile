ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=2.2.3
ARG COMMIT=067f2e83fb5ede55920472714166384fb212a5aa

RUN dnf install -y \
      gcc gcc-c++ make cmake autoconf automake libtool pkgconf-devel \
      readline-devel ncurses-devel \
      libX11-devel libXaw-devel libXrender-devel libXext-devel libXt-devel \
      zlib-devel libpng-devel libjpeg-turbo-devel \
      curl-devel libxml2-devel \
      cairo-devel pixman-devel fontconfig-devel freetype-devel \
      gd-devel jasper-devel \
      libgeotiff-devel libtiff-devel proj-devel \
      git && \
    dnf clean all

ENV GADDIR=/usr/local/lib/grads/data

RUN mkdir -p /tmp/build && \
    cd /tmp/build && \
    git clone --depth 1 --branch v${VERSION} https://github.com/j-m-adams/GrADS.git . && \
    test "$(git rev-parse HEAD)" = "${COMMIT}" && \
    mkdir -p supplibs/lib supplibs/include && \
    autoreconf -fi && \
    CAIRO_CFLAGS="-I/usr/include/cairo -I/usr/include/freetype2" CAIRO_LIBS="-lcairo" ./configure --prefix=/usr/local --libdir=/usr/local/lib && \
    make -j$(nproc) && \
    make install && \
    mkdir -p /usr/local/lib/grads/data && \
    cp -r data/* /usr/local/lib/grads/data/ && \
    printf 'gxdisplay Cairo /usr/local/lib/libgxdCairo.so\ngxprint Cairo /usr/local/lib/libgxpCairo.so\ngxdisplay X11 /usr/local/lib/libgxdX11.so\ngxdisplay gxdummy /usr/local/lib/libgxdummy.so\ngxprint GD /usr/local/lib/libgxpGD.so\ngxprint gxdummy /usr/local/lib/libgxdummy.so\n' > /usr/local/lib/grads/data/udpt && \
    cd / && rm -rf /tmp/build

RUN /usr/local/bin/grads -help 2>&1 | grep -q "version ${VERSION}" && \
    test -s "${GADDIR}/udpt" && \
    test -f "${GADDIR}/font0.dat" && \
    for lib in libgxdCairo libgxpCairo libgxdX11 libgxdummy libgxpGD; do \
      test -e "/usr/local/lib/${lib}.so" || exit 1; \
    done
