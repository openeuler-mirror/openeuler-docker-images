ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=7.3
ARG LINUX_COMMIT=c03c1a14507dfaf8b856c2608f9ac216021fc222

RUN dnf install -y \
      gcc make binutils \
      bc bison flex \
      openssl openssl-devel elfutils-libelf-devel \
      perl gawk \
      git patch diffutils findutils \
      tar gzip bzip2 xz cpio \
    && dnf clean all \
    && rm -rf /var/cache/dnf/*

RUN for attempt in 1 2 3; do \
        git -c http.lowSpeedLimit=1000 -c http.lowSpeedTime=60 clone --depth 1 --branch v${VERSION} https://github.com/torvalds/linux.git /opt/linux-${VERSION} && break; \
        rm -rf /opt/linux-${VERSION}; \
        if [ "$${attempt}" = "3" ]; then exit 1; fi; \
        sleep 5; \
    done && \
    test "$(git -C /opt/linux-${VERSION} rev-parse HEAD)" = "${LINUX_COMMIT}"

WORKDIR /opt/linux-${VERSION}

RUN make defconfig && make -j"$(nproc)" vmlinux && make -j"$(nproc)" modules

FROM ${BASE}

ARG VERSION=7.3

RUN dnf install -y \
      gcc make binutils \
      bc bison flex \
      openssl openssl-devel elfutils-libelf-devel \
      perl gawk \
      git patch diffutils findutils \
      tar gzip bzip2 xz cpio \
    && dnf clean all \
    && rm -rf /var/cache/dnf/*

COPY --from=builder /opt/linux-${VERSION} /opt/linux-${VERSION}

WORKDIR /opt/linux-${VERSION}

CMD ["bash"]
