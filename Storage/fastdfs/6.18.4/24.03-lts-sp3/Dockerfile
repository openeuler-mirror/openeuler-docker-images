ARG BASE=openeuler/openeuler:24.03-lts-sp3
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)
ARG VERSION=6.18.4

RUN dnf install -y gcc make cmake perl git \
    && dnf clean all \
    && rm -rf /var/cache/dnf

WORKDIR /opt

RUN git clone -b V1.0.90 --depth 1 https://github.com/happyfish100/libfastcommon.git \
    && cd libfastcommon \
    && ./make.sh clean \
    && ./make.sh \
    && ./make.sh install \
    && cd .. \
    && rm -rf libfastcommon

RUN git clone -b V1.2.18 --depth 1 https://github.com/happyfish100/libserverframe.git \
    && cd libserverframe \
    && ./make.sh clean \
    && ./make.sh \
    && ./make.sh install \
    && cd .. \
    && rm -rf libserverframe

RUN git clone -b V${VERSION} --depth 1 https://github.com/happyfish100/fastdfs.git \
    && cd fastdfs \
    && ./make.sh clean \
    && ./make.sh \
    && ./make.sh install \
    && cd .. \
    && rm -rf fastdfs

CMD ["fdfs_storaged", "--help"]
