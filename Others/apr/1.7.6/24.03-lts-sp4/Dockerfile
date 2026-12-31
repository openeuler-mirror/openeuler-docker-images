ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder
ARG VERSION=1.7.6

RUN dnf install -y \
      gcc gcc-c++ make \
      curl tar gzip && \
    dnf clean all && \
    rm -rf /var/cache/dnf

WORKDIR /usr/src/apr

RUN for url in \
      https://dlcdn.apache.org/apr/apr-${VERSION}.tar.gz \
      https://downloads.apache.org/apr/apr-${VERSION}.tar.gz \
      https://archive.apache.org/dist/apr/apr-${VERSION}.tar.gz; do \
      curl -fSL --connect-timeout 20 --retry 2 --retry-delay 2 -o apr-${VERSION}.tar.gz "$url" && break; \
    done && \
    echo "6a10e7f7430510600af25fabf466e1df61aaae910bf1dc5d10c44a4433ccc81d *apr-${VERSION}.tar.gz" | sha256sum -c - && \
    tar -xzf apr-${VERSION}.tar.gz --strip-components=1 && \
    ./configure --prefix=/usr/local/apr && \
    make -j$(nproc) && \
    make install && \
    rm -f apr-${VERSION}.tar.gz

FROM ${BASE}
ARG VERSION=1.7.6
COPY --from=builder /usr/local/apr /usr/local/apr
ENV LD_LIBRARY_PATH=/usr/local/apr/lib
ENV PATH=/usr/local/apr/bin:${PATH}
USER root
CMD ["/usr/local/apr/bin/apr-1-config", "--version"]
