ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=1.0.1

RUN dnf install -y \
      gcc make meson ninja-build pkgconfig \
      libtraceevent-devel pciutils-devel sqlite-devel \
      curl tar gzip findutils \
    && dnf clean all && \
    rm -rf /var/cache/dnf

WORKDIR /usr/src

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o rasdaemon-${VERSION}.tar.gz \
      https://github.com/mchehab/rasdaemon/archive/refs/tags/v${VERSION}.tar.gz \
    && tar -zxf rasdaemon-${VERSION}.tar.gz \
    && rm -f rasdaemon-${VERSION}.tar.gz

WORKDIR /usr/src/rasdaemon-${VERSION}

RUN meson setup build \
      --prefix=/usr \
      --sysconfdir=/etc \
      --localstatedir=/var \
      -Dsqlite3=enabled \
      -Daer=enabled \
    && meson compile -C build \
    && DESTDIR=/fakeroot meson install -C build

FROM ${BASE}

ARG VERSION=1.0.1

RUN dnf install -y \
      libtraceevent pciutils sqlite \
      python3-sqlalchemy hwdata \
    && dnf clean all && \
    rm -rf /var/cache/dnf

COPY --from=builder /fakeroot /

RUN mkdir -p /var/lib/rasdaemon

VOLUME ["/var/lib/rasdaemon"]

USER root

CMD ["/usr/sbin/rasdaemon", "-f", "-r"]
