ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM $BASE AS builder

ARG VERSION=9.2.2

RUN dnf install -y \
      gcc gcc-c++ make \
      openssl-devel \
      curl ca-certificates tar gzip && \
    dnf clean all

RUN curl -fSL --connect-timeout 30 --retry 3 -o valkey.tar.gz \
      https://github.com/valkey-io/valkey/archive/refs/tags/${VERSION}.tar.gz && \
    mkdir -p /valkey && \
    tar -zxf valkey.tar.gz -C /valkey --strip-components=1 && \
    rm -f valkey.tar.gz && \
    make -C /valkey -j "$(nproc)" BUILD_TLS=yes MALLOC=libc && \
    make -C /valkey BUILD_TLS=yes MALLOC=libc install

FROM $BASE

RUN dnf install -y \
      openssl-libs \
      shadow-utils && \
    dnf clean all && \
    groupadd -r valkey && \
    useradd -r -g valkey valkey && \
    mkdir -p /data /etc/valkey /usr/share/licenses/valkey && \
    chown valkey:valkey /data

COPY --from=builder /usr/local/bin/ /usr/local/bin/
COPY --from=builder /valkey/valkey.conf /etc/valkey/valkey.conf
COPY --from=builder /valkey/COPYING /usr/share/licenses/valkey/COPYING
COPY --from=builder /valkey/LICENSES /usr/share/licenses/valkey/LICENSES

EXPOSE 6379

VOLUME /data

WORKDIR /data

USER valkey

HEALTHCHECK --interval=30s --timeout=3s --start-period=30s --retries=3 \
    CMD valkey-cli -h 127.0.0.1 -p 6379 PING | grep -qE 'PONG|NOAUTH' || exit 1

ENTRYPOINT ["valkey-server"]

CMD ["/etc/valkey/valkey.conf", "--bind", "0.0.0.0", "--protected-mode", "no", "--dir", "/data", "--pidfile", "/data/valkey.pid"]
