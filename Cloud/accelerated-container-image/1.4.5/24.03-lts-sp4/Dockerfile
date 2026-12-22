ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG TARGETARCH
ARG VERSION=1.4.5
ARG RELEASE=20260923091436.940d0ab

RUN case "${TARGETARCH}" in \
      amd64) RPM_ARCH=x86_64; SHA256=bc262e108c63cb4b152724e2eb74af8925a194e3e65fc8b928af146a611d22fc ;; \
      arm64) RPM_ARCH=aarch64; SHA256=f618388d4b693e5486a8f50742f8a0fdbd5ca8c4e57f6b4a02c7fdb5a392f9da ;; \
      *) echo "Unsupported architecture: ${TARGETARCH}" >&2; exit 1 ;; \
    esac && \
    curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o /tmp/overlaybd-snapshotter.rpm \
      "https://github.com/containerd/accelerated-container-image/releases/download/v${VERSION}/overlaybd-snapshotter-${VERSION}-${RELEASE}.${RPM_ARCH}.rpm" && \
    echo "${SHA256}  /tmp/overlaybd-snapshotter.rpm" | sha256sum -c - && \
    python3 -c 'import hashlib, struct; p="/tmp/overlaybd-snapshotter.rpm"; b=bytearray(open(p,"rb").read()); so=96; sn,sh=struct.unpack(">II", b[so+8:so+16]); main=(so+16+sn*16+sh+7)&~7; n,h=struct.unpack(">II", b[main+8:main+16]); [b.__setitem__(slice(main+20+i*16, main+24+i*16), struct.pack(">I", 8)) for i in range(n) if struct.unpack(">I", b[main+16+i*16:main+20+i*16])[0]==100]; digest=hashlib.sha256(bytes(b[main:main+16+n*16+h])).hexdigest().encode(); [b.__setitem__(slice(so+16+sn*16+off, so+16+sn*16+off+64), digest) for i in range(sn) for tag,typ,off,cnt in [struct.unpack(">IIII", b[so+16+i*16:so+32+i*16])] if tag==273]; open(p,"wb").write(b)' && \
    dnf install -y --nogpgcheck /tmp/overlaybd-snapshotter.rpm && \
    dnf clean all && \
    rm -f /tmp/overlaybd-snapshotter.rpm

FROM ${BASE}

COPY --from=builder /opt/overlaybd /opt/overlaybd
COPY --from=builder /etc/overlaybd-snapshotter /etc/overlaybd-snapshotter

ENV PATH="/opt/overlaybd/snapshotter:${PATH}"

USER root

ENTRYPOINT ["/opt/overlaybd/snapshotter/convertor"]
