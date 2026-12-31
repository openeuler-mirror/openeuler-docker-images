ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=3.55.0

RUN dnf install -y \
      gcc make \
      tcl \
      && dnf clean all

RUN curl -fSL --connect-timeout 30 --retry 3 -o /tmp/sqlite.tar.gz \
      https://github.com/sqlite/sqlite/archive/refs/tags/version-${VERSION}.tar.gz && \
    mkdir -p /sqlite && \
    tar -zxf /tmp/sqlite.tar.gz -C /sqlite --strip-components=1 && \
    rm -f /tmp/sqlite.tar.gz && \
    cd /sqlite && \
    ./configure --all --prefix=/usr/local --disable-static && \
    make -j$(nproc) && \
    make install

FROM ${BASE}

COPY --from=builder /usr/local/bin/sqlite3 /usr/local/bin/sqlite3
COPY --from=builder /usr/local/lib /usr/local/lib
COPY --from=builder /usr/local/include /usr/local/include

ENV LD_LIBRARY_PATH=/usr/local/lib

WORKDIR /workspace

CMD ["bash"]
