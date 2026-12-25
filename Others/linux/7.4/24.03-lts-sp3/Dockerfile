ARG BASE=openeuler/openeuler:24.03-lts-sp3
FROM ${BASE} AS builder
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=7.4
ARG LINUX_COMMIT=87b69755cfd30f028f8f8822a7f1ea88036f7d88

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
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=7.4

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
