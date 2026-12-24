ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=1.0.19

RUN dnf install -y \
      gcc gcc-c++ make cmake \
      git tar gzip ca-certificates \
      pkgconf autoconf automake libtool \
      libaio-devel libcurl-devel openssl-devel libnl3-devel \
      zlib-devel zstd-devel liburing-devel \
      e2fsprogs-devel rapidjson-devel yaml-cpp-devel && \
    dnf clean all && rm -rf /var/cache/dnf

WORKDIR /opt/overlaybd-src

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o overlaybd.tar.gz \
      "https://github.com/containerd/overlaybd/archive/refs/tags/v${VERSION}.tar.gz" && \
    echo "08113af1045b2f815ad9ac2ac230488031837d350efe7ef97f149e022514091e  overlaybd.tar.gz" | sha256sum -c - && \
    tar -xzf overlaybd.tar.gz --strip-components=1 && \
    rm -f overlaybd.tar.gz

RUN mkdir -p /opt/deps/photon /opt/deps/e2fsprogs /opt/deps/tcmu /opt/deps/ocf && \
    curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o /opt/deps/photon.tar.gz \
      "https://github.com/alibaba/PhotonLibOS/archive/refs/tags/v0.9.6.tar.gz" && \
    echo "7b7231ccb3c8b0a92fb1433e207a69d0c0a17f4515e76c42622b151cdfbd1a6b  /opt/deps/photon.tar.gz" | sha256sum -c - && \
    tar -xzf /opt/deps/photon.tar.gz -C /opt/deps/photon --strip-components=1 && \
    rm -f /opt/deps/photon.tar.gz && \
    curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o /opt/deps/e2fsprogs.tar.gz \
      "https://github.com/data-accelerator/e2fsprogs/archive/404deb95e6b0ed0ceb0148d289977e65bee7f8d0.tar.gz" && \
    echo "2c3efbc3f98c6db52425fe4f5d04194c3f4abbb2676388617c57127c3d30a5a1  /opt/deps/e2fsprogs.tar.gz" | sha256sum -c - && \
    tar -xzf /opt/deps/e2fsprogs.tar.gz -C /opt/deps/e2fsprogs --strip-components=1 && \
    rm -f /opt/deps/e2fsprogs.tar.gz && \
    curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o /opt/deps/tcmu.tar.gz \
      "https://github.com/data-accelerator/photon-libtcmu/archive/813fd65361bb2f348726b9c41478a44211847614.tar.gz" && \
    echo "05e018ca09247f60d6c4b4dcdebdd8f93d90cdd0f645bac86433a11f974ab154  /opt/deps/tcmu.tar.gz" | sha256sum -c - && \
    tar -xzf /opt/deps/tcmu.tar.gz -C /opt/deps/tcmu --strip-components=1 && \
    rm -f /opt/deps/tcmu.tar.gz && \
    curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o /opt/deps/ocf.tar.gz \
      "https://github.com/Open-CAS/ocf/archive/refs/tags/v21.6.4.tar.gz" && \
    echo "6b4a0e34570eba43d0e42ecec4d5817a54717c01bc53aec405c94b6dd9d2016b  /opt/deps/ocf.tar.gz" | sha256sum -c - && \
    tar -xzf /opt/deps/ocf.tar.gz -C /opt/deps/ocf --strip-components=1 && \
    rm -f /opt/deps/ocf.tar.gz

RUN ln -sf /usr/lib64/liburing.so.2.4 /usr/lib64/liburing.so.2.3 && \
    cmake -S /opt/overlaybd-src -B /opt/overlaybd-src/build \
      -DCMAKE_BUILD_TYPE=Release \
      -DOBD_VER=overlaybd/${VERSION} \
      -DBUILD_TESTING=OFF \
      -DENABLE_DSA=OFF \
      -DENABLE_ISAL=OFF \
      -DBUILD_UBLK_FRONTEND=OFF \
      -DFETCHCONTENT_SOURCE_DIR_PHOTON=/opt/deps/photon \
      -DFETCHCONTENT_SOURCE_DIR_E2FSPROGS=/opt/deps/e2fsprogs \
      -DFETCHCONTENT_SOURCE_DIR_TCMU=/opt/deps/tcmu \
      -DFETCHCONTENT_SOURCE_DIR_OCF_LIB=/opt/deps/ocf && \
    cmake --build /opt/overlaybd-src/build -j"$(nproc)" && \
    cmake --install /opt/overlaybd-src/build && \
    test -x /opt/overlaybd/bin/overlaybd-tcmu

FROM ${BASE}

ARG VERSION=1.0.19

RUN dnf install -y \
      libaio libcurl openssl-libs libnl3 \
      zstd zlib liburing e2fsprogs ca-certificates && \
    dnf clean all && rm -rf /var/cache/dnf

COPY --from=builder /opt/overlaybd /opt/overlaybd
COPY --from=builder /etc/overlaybd /etc/overlaybd
COPY --from=builder /opt/overlaybd-src/LICENSE /usr/local/share/licenses/overlaybd/LICENSE

RUN mkdir -p /opt/overlaybd/registry_cache /opt/overlaybd/gzip_cache /var/log

ENV PATH=/opt/overlaybd/bin:${PATH}
ENV LD_LIBRARY_PATH=/opt/overlaybd/lib
ENV VERSION=${VERSION}

WORKDIR /opt/overlaybd

USER root

CMD ["/opt/overlaybd/bin/overlaybd-tcmu"]
