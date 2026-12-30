ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=9.9.1

RUN dnf install -y --setopt=install_weak_deps=False \
      gcc gcc-c++ make cmake ninja-build pkgconf-pkg-config \
      sqlite-devel libtiff-devel libcurl-devel \
      curl tar gzip ca-certificates \
    && dnf clean all \
    && rm -rf /var/cache/dnf

WORKDIR /opt

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o proj-${VERSION}.tar.gz \
      https://github.com/OSGeo/PROJ/releases/download/${VERSION}/proj-${VERSION}.tar.gz \
    && echo "76ec5be59aa6efb5698957767572b66f  proj-${VERSION}.tar.gz" | md5sum -c - \
    && tar -zxf proj-${VERSION}.tar.gz \
    && rm proj-${VERSION}.tar.gz

RUN cmake -S /opt/proj-${VERSION} -B /opt/proj-build \
      -G Ninja \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_INSTALL_PREFIX=/usr/local \
      -DBUILD_SHARED_LIBS=ON \
      -DENABLE_TIFF=ON \
      -DENABLE_CURL=ON \
      -DBUILD_TESTING=OFF \
    && cmake --build /opt/proj-build -j"$(nproc)" \
    && DESTDIR=/opt/proj-root cmake --install /opt/proj-build

FROM ${BASE}

ARG VERSION=9.9.1

RUN dnf install -y --setopt=install_weak_deps=False \
      sqlite libtiff libcurl ca-certificates \
    && dnf clean all \
    && rm -rf /var/cache/dnf

COPY --from=builder /opt/proj-root/usr/ /usr/

RUN printf '/usr/local/lib64\n/usr/local/lib\n' > /etc/ld.so.conf.d/proj.conf \
    && ldconfig

ENV PROJ_DATA=/usr/local/share/proj

USER root

CMD ["bash"]
