ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder
ARG VERSION=1.5.5
ARG TARGETARCH

RUN set -eux; \
    case "${TARGETARCH:-$(uname -m)}" in \
        amd64|x86_64) \
            ARCH="x86_64"; \
            SHA256="aadfd9ec317c8b65c85b870c27cb60ce3f105414c21045c38828de815ad3c426" \
            ;; \
        arm64|aarch64) \
            ARCH="aarch64"; \
            SHA256="94f4b62fc9c7f317f28cc01eff212e3a299781a5be34b88c08f86278ad83f72b" \
            ;; \
        *) \
            echo "Unsupported architecture: ${TARGETARCH:-$(uname -m)}" >&2; \
            exit 1 \
            ;; \
    esac; \
    curl -fSL --connect-timeout 30 --max-time 600 --retry 3 \
        -o "/tmp/clamav-${VERSION}.linux.${ARCH}.rpm" \
        "https://github.com/Cisco-Talos/clamav/releases/download/clamav-${VERSION}/clamav-${VERSION}.linux.${ARCH}.rpm"; \
    echo "${SHA256}  /tmp/clamav-${VERSION}.linux.${ARCH}.rpm" | sha256sum -c -; \
    rpm -i --nosignature "/tmp/clamav-${VERSION}.linux.${ARCH}.rpm"; \
    rm -f "/tmp/clamav-${VERSION}.linux.${ARCH}.rpm"; \
    rm -rf /usr/local/lib64/libclamav_rust.a \
           /usr/local/lib64/pkgconfig \
           /usr/local/include \
           /usr/local/share/doc \
           /usr/local/share/man

FROM ${BASE}

ENV PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin

RUN dnf install -y shadow-utils && \
    groupadd -r clamav && \
    useradd -r -g clamav -d /var/lib/clamav -s /bin/false clamav && \
    dnf clean all

COPY --from=builder /usr/local /usr/local
COPY clamd.conf /etc/clamav/clamd.conf
COPY freshclam.conf /etc/clamav/freshclam.conf
COPY docker-entrypoint.sh /init

RUN mkdir -p /etc/clamav/certs && \
    cp -a /usr/local/etc/certs/. /etc/clamav/certs/ && \
    ln -sf /etc/clamav/clamd.conf /usr/local/etc/clamd.conf && \
    ln -sf /etc/clamav/freshclam.conf /usr/local/etc/freshclam.conf && \
    install -d -g clamav -o clamav -m 755 /var/lib/clamav /var/log/clamav && \
    install -d -g clamav -o clamav -m 775 /run/clamav && \
    chmod 755 /init

VOLUME ["/var/lib/clamav"]
EXPOSE 3310
HEALTHCHECK --start-period=6m CMD clamdscan --config-file=/etc/clamav/clamd.conf --ping 1
ENTRYPOINT ["/init"]
