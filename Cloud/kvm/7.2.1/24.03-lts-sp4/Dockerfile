ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=7.2.1
ARG KERNEL_SHA256=4158098c8a28ea8fbe068c855d3aa6341e03d06282add3cb9049f3a24e4557b3
ARG KVM_SOURCE_URL=https://git.kernel.org/pub/scm/virt/kvm/kvm
ARG KERNEL_TARBALL_URL=https://cdn.kernel.org/pub/linux/kernel/v7.x/linux-${VERSION}.tar.xz

RUN dnf install -y \
      gcc make binutils \
      bc bison flex \
      openssl openssl-devel elfutils-libelf-devel \
      perl gawk \
      git patch diffutils findutils \
      tar gzip bzip2 xz cpio curl \
    && dnf clean all \
    && rm -rf /var/cache/dnf

RUN mkdir -p /opt/kvm-${VERSION} && \
    curl -fSL --connect-timeout 30 --max-time 900 --retry 3 --retry-delay 5 -o /tmp/linux-${VERSION}.tar.xz ${KERNEL_TARBALL_URL} && \
    echo "${KERNEL_SHA256}  /tmp/linux-${VERSION}.tar.xz" | sha256sum -c - && \
    tar -xJf /tmp/linux-${VERSION}.tar.xz --strip-components=1 -C /opt/kvm-${VERSION} && \
    rm -f /tmp/linux-${VERSION}.tar.xz

WORKDIR /opt/kvm-${VERSION}

RUN make defconfig && \
    if [ "$(uname -m)" = "x86_64" ]; then \
      scripts/config --enable VIRTUALIZATION --enable KVM --enable KVM_INTEL --enable KVM_AMD; \
    fi && \
    make olddefconfig && \
    make -j"$(nproc)" vmlinux && \
    make -j"$(nproc)" modules

RUN install -m 0755 tools/kvm/kvm_stat/kvm_stat /usr/local/bin/kvm_stat

FROM ${BASE}

ARG VERSION=7.2.1
ARG KVM_SOURCE_URL=https://git.kernel.org/pub/scm/virt/kvm/kvm

LABEL org.opencontainers.image.source="${KVM_SOURCE_URL}"

RUN dnf install -y \
      gcc make binutils \
      bc bison flex \
      openssl openssl-devel elfutils-libelf-devel \
      perl gawk \
      git patch diffutils findutils \
      tar gzip bzip2 xz cpio \
    && dnf clean all \
    && rm -rf /var/cache/dnf

COPY --from=builder /opt/kvm-${VERSION} /opt/kvm-${VERSION}
COPY --from=builder /usr/local/bin/kvm_stat /usr/local/bin/kvm_stat
COPY --from=builder /opt/kvm-${VERSION}/COPYING /usr/share/licenses/kvm/COPYING
COPY --from=builder /opt/kvm-${VERSION}/LICENSES /usr/share/licenses/kvm/LICENSES

WORKDIR /opt/kvm-${VERSION}

USER root

CMD ["bash"]
