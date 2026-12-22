ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=3.15.0

RUN dnf install -y \
      gcc make tar gzip \
      curl \
    && dnf clean all \
    && rm -rf /var/cache/dnf

WORKDIR /opt

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o pciutils-${VERSION}.tar.gz \
      https://github.com/pciutils/pciutils/releases/download/v${VERSION}/pciutils-${VERSION}.tar.gz \
    && tar -zxf pciutils-${VERSION}.tar.gz \
    && rm pciutils-${VERSION}.tar.gz

WORKDIR /opt/pciutils-${VERSION}

RUN make -j$(nproc) PREFIX=/usr/local ZLIB=no DNS=yes LIBKMOD=no HWDB=no \
    && make install PREFIX=/usr/local ZLIB=no DNS=yes LIBKMOD=no HWDB=no DESTDIR=/opt/pciutils \
    && mkdir -p /opt/pciutils/usr/local/share/licenses/pciutils \
    && cp COPYING /opt/pciutils/usr/local/share/licenses/pciutils/COPYING

FROM ${BASE}

ARG VERSION=3.15.0

RUN dnf install -y \
      curl ca-certificates \
    && dnf clean all \
    && rm -rf /var/cache/dnf

COPY --from=builder /opt/pciutils/usr/local/ /usr/local/

USER root

CMD ["bash"]
