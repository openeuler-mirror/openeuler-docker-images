ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=2.32.1
ARG TARBALL_SHA256=d9f7179ab0e14a3db9b610fac22793854a1435e8423ec9ce07f4cbedc5f92f5e

RUN dnf install -y \
      gcc gcc-c++ make \
      autoconf automake libtool \
      curl \
    && if [ "$(uname -m)" = "x86_64" ]; then dnf install -y nasm; fi \
    && dnf clean all \
    && rm -rf /var/cache/dnf

WORKDIR /opt/isa-l

RUN curl -fSL --connect-timeout 30 --max-time 300 --retry 3 --retry-delay 5 \
      -o isa-l-${VERSION}.tar.gz \
      https://github.com/intel/isa-l/archive/refs/tags/v${VERSION}.tar.gz && \
    echo "${TARBALL_SHA256}  isa-l-${VERSION}.tar.gz" | sha256sum -c - && \
    tar -xzf isa-l-${VERSION}.tar.gz --strip-components=1 && \
    rm -f isa-l-${VERSION}.tar.gz

RUN ./autogen.sh && \
    ./configure --prefix=/usr --libdir=/usr/lib64 --enable-programs && \
    make -j"$(nproc)" && \
    make install && \
    ldconfig

FROM ${BASE}

ARG VERSION=2.32.1

RUN dnf install -y \
      gcc gcc-c++ make \
    && dnf clean all \
    && rm -rf /var/cache/dnf

COPY --from=builder /usr/lib64/libisal.so* /usr/lib64/
COPY --from=builder /usr/lib64/libisal.a /usr/lib64/
COPY --from=builder /usr/lib64/pkgconfig/libisal.pc /usr/lib64/pkgconfig/
COPY --from=builder /usr/include/isa-l /usr/include/isa-l
COPY --from=builder /usr/include/isa-l.h /usr/include/isa-l.h
COPY --from=builder /usr/bin/igzip /usr/bin/igzip
COPY --from=builder /usr/share/man/man1/igzip.1 /usr/share/man/man1/igzip.1
COPY --from=builder /opt/isa-l/LICENSE /usr/share/licenses/isa-l/LICENSE

RUN ldconfig

ENV LD_LIBRARY_PATH=/usr/lib64

USER root

CMD ["bash"]
