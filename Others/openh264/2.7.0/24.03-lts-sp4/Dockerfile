ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=2.7.0

RUN dnf install -y \
      gcc gcc-c++ make \
      tar gzip curl \
    && if [ "$(uname -m)" = "x86_64" ]; then dnf install -y nasm; fi \
    && dnf clean all \
    && rm -rf /var/cache/dnf

WORKDIR /opt

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o openh264-${VERSION}.tar.gz \
      https://github.com/cisco/openh264/archive/refs/tags/v${VERSION}.tar.gz \
    && tar -zxf openh264-${VERSION}.tar.gz \
    && rm openh264-${VERSION}.tar.gz

WORKDIR /opt/openh264-${VERSION}

RUN make -j$(nproc) PREFIX=/usr/local \
    && make install PREFIX=/usr/local DESTDIR=/opt/openh264 \
    && mkdir -p /opt/openh264/usr/local/bin /opt/openh264/usr/local/share/licenses/openh264 \
    && install -m 755 h264enc h264dec /opt/openh264/usr/local/bin/ \
    && cp LICENSE /opt/openh264/usr/local/share/licenses/openh264/LICENSE

FROM ${BASE}

ARG VERSION=2.7.0

RUN dnf install -y \
      libstdc++ \
    && dnf clean all \
    && rm -rf /var/cache/dnf

COPY --from=builder /opt/openh264/usr/local/ /usr/local/

RUN echo '/usr/local/lib' > /etc/ld.so.conf.d/openh264.conf && ldconfig

USER root

CMD ["bash"]
