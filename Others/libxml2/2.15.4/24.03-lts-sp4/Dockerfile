ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=2.15.4

RUN dnf install -y \
      gcc make \
      curl xz \
    && dnf clean all

WORKDIR /opt

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o libxml2-${VERSION}.tar.xz \
      https://download.gnome.org/sources/libxml2/2.15/libxml2-${VERSION}.tar.xz && \
    echo "98087fd181d9070724f3fbc65c7377db03038eb92bd882374daff44940138821  libxml2-${VERSION}.tar.xz" | sha256sum -c - && \
    tar -xJf libxml2-${VERSION}.tar.xz && \
    rm libxml2-${VERSION}.tar.xz

WORKDIR /opt/libxml2-${VERSION}

RUN ./configure \
      --prefix=/usr/local \
      --libdir=/usr/local/lib64 && \
    make -j$(nproc) && \
    make install DESTDIR=/opt/libxml2 && \
    mkdir -p /opt/libxml2/usr/local/share/licenses/libxml2 && \
    cp Copyright /opt/libxml2/usr/local/share/licenses/libxml2/Copyright

FROM ${BASE}

ARG VERSION=2.15.4

RUN dnf install -y \
      pkgconf \
    && dnf clean all

COPY --from=builder /opt/libxml2/usr/local/ /usr/local/

RUN printf '/usr/local/lib64\n' > /etc/ld.so.conf.d/libxml2.conf && \
    ln -sf libxml-2.0.pc /usr/local/lib64/pkgconfig/libxml2.pc && \
    ldconfig

ENV PKG_CONFIG_PATH=/usr/local/lib64/pkgconfig

USER root

CMD ["bash"]
