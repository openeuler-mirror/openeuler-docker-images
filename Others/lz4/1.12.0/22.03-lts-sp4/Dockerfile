ARG BASE=openeuler/openeuler:22.03-lts-sp4
FROM ${BASE} AS builder
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=1.12.0

RUN dnf install -y \
      gcc make findutils \
    && dnf clean all \
    && rm -rf /var/cache/dnf

WORKDIR /opt

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o lz4-${VERSION}.tar.gz \
      https://github.com/lz4/lz4/releases/download/v${VERSION}/lz4-${VERSION}.tar.gz \
    && echo "90da509d3f0e5d4c6457ab1046a32c986a8e0785ab899086df1cffbcc2220954  lz4-${VERSION}.tar.gz" | sha256sum -c - \
    && tar -zxf lz4-${VERSION}.tar.gz \
    && rm lz4-${VERSION}.tar.gz

WORKDIR /opt/lz4-${VERSION}

RUN make -j$(nproc) \
    && make install DESTDIR=/opt/lz4 \
    && mkdir -p /opt/lz4/usr/local/share/licenses/lz4 \
    && cp LICENSE /opt/lz4/usr/local/share/licenses/lz4/LICENSE \
    && cp lib/LICENSE /opt/lz4/usr/local/share/licenses/lz4/LICENSE.library \
    && cp programs/COPYING /opt/lz4/usr/local/share/licenses/lz4/COPYING

FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=1.12.0

COPY --from=builder /opt/lz4/usr/local/ /usr/local/

RUN printf '/usr/local/lib\n' > /etc/ld.so.conf.d/lz4.conf \
    && ldconfig

ENV PKG_CONFIG_PATH=/usr/local/lib/pkgconfig

USER root

CMD ["bash"]
