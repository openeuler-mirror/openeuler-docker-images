ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=6.6.102
ARG OPENANOLIS_COMMIT=bb9c90ab9c5a1a933a0dfd302a3fde73642b2b06

RUN dnf install -y \
      gcc make binutils \
      bc bison flex \
      openssl openssl-devel elfutils-libelf-devel \
      dwarves perl gawk python3 \
      git patch diffutils findutils rsync \
      tar gzip bzip2 xz cpio \
    && dnf clean all \
    && rm -rf /var/cache/dnf/*

RUN for attempt in 1 2 3; do \
        git -c http.lowSpeedLimit=1000 -c http.lowSpeedTime=60 clone --depth 1 --branch v${VERSION} https://gitee.com/anolis/cloud-kernel.git /opt/openanolis-${VERSION} && break; \
        rm -rf /opt/openanolis-${VERSION}; \
        if [ "$${attempt}" = "3" ]; then exit 1; fi; \
        sleep 5; \
    done && \
    test "$(git -C /opt/openanolis-${VERSION} rev-parse HEAD)" = "${OPENANOLIS_COMMIT}"

WORKDIR /opt/openanolis-${VERSION}

RUN make defconfig && make -j"$(nproc)" vmlinux && make -j"$(nproc)" modules

FROM ${BASE}

ARG VERSION=6.6.102

RUN dnf install -y \
      gcc make binutils \
      bc bison flex \
      openssl openssl-devel elfutils-libelf-devel \
      dwarves perl gawk python3 \
      git patch diffutils findutils rsync \
      tar gzip bzip2 xz cpio \
    && dnf clean all \
    && rm -rf /var/cache/dnf/*

COPY --from=builder /opt/openanolis-${VERSION} /opt/openanolis-${VERSION}

WORKDIR /opt/openanolis-${VERSION}

USER root

CMD ["bash"]
