ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=7ee75e1

RUN dnf install -y \
      git gcc gcc-c++ make \
      autoconf automake libtool \
      hdf5-devel netcdf-devel \
      libX11-devel libXaw-devel libXt-devel libpng-devel && \
    dnf clean all

RUN git clone https://github.com/iem-projects/ncview.git && \
    cd ncview && \
    git checkout ${VERSION} && \
    aclocal -I m4macros && autoconf && autoheader && automake -a && \
    ./configure --prefix=/usr/local && \
    make -j $(nproc) && \
    make install

RUN echo /usr/local/lib > /etc/ld.so.conf.d/local.conf && ldconfig
