ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=1.15

RUN dnf install -y \
      gcc make \
      tar gzip curl \
    && dnf clean all \
    && rm -rf /var/cache/dnf

WORKDIR /build

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o gzip-${VERSION}.tar.gz \
      https://ftp.gnu.org/gnu/gzip/gzip-${VERSION}.tar.gz \
    && echo "545886cf57fa88a65e967fbf705903d7fcb2567c82c7342493e82e8d7b1a210b  gzip-${VERSION}.tar.gz" | sha256sum -c - \
    && tar -xzf gzip-${VERSION}.tar.gz \
    && rm gzip-${VERSION}.tar.gz

WORKDIR /build/gzip-${VERSION}

RUN ./configure --prefix=/usr \
    && if [ "$(uname -m)" = "aarch64" ]; then \
         make -j"$(nproc)" CPPFLAGS="-include asm/sigcontext.h"; \
       else \
         make -j"$(nproc)"; \
       fi \
    && make install DESTDIR=/install

FROM ${BASE}

ARG VERSION=1.15

COPY --from=builder /install/usr /usr
COPY --from=builder /build/gzip-${VERSION}/COPYING /usr/share/licenses/gzip/COPYING

USER root

CMD ["bash"]
