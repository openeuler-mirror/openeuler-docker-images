ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder
ARG VERSION=1.6.1
ARG GO_VERSION=1.26.10
ARG TARGETARCH
RUN dnf install -y \
      gcc gcc-c++ make git patch findutils tar gzip \
      autoconf automake libtool pkgconf-pkg-config \
      libseccomp-devel libtalloc-devel libattr-devel protobuf-c-devel \
      fuse3-devel libarchive-devel zlib-devel \
      lzo-devel lz4-devel xz-devel zstd-devel \
      cryptsetup curl ca-certificates which && \
    dnf clean all
ENV PATH=/usr/local/go/bin:${PATH}
RUN case "${TARGETARCH}" in \
      amd64) GOARCH=amd64 ;; \
      arm64) GOARCH=arm64 ;; \
      *) echo "unsupported architecture: ${TARGETARCH}" >&2; exit 1 ;; \
    esac && \
    curl -fsSL --connect-timeout 30 --retry 3 --retry-delay 5 -o /tmp/go${GO_VERSION}.tar.gz https://dl.google.com/go/go${GO_VERSION}.linux-${GOARCH}.tar.gz && \
    tar -C /usr/local -xzf /tmp/go${GO_VERSION}.tar.gz && \
    rm -f /tmp/go${GO_VERSION}.tar.gz
WORKDIR /apptainer
RUN curl -fsSL --connect-timeout 30 --retry 3 --retry-delay 5 -o /tmp/apptainer.tar.gz https://github.com/apptainer/apptainer/releases/download/v${VERSION}/apptainer-${VERSION}.tar.gz && \
    tar -xzf /tmp/apptainer.tar.gz -C /apptainer --strip-components=1 && \
    rm -f /tmp/apptainer.tar.gz
RUN sed -i 's/curl -f -L -sS/curl -f -L -sS --connect-timeout 30 --retry 3 --retry-delay 5/' scripts/download-dependencies && \
    ./scripts/download-dependencies && \
    ./scripts/compile-dependencies
RUN ./mconfig --without-suid --prefix=/usr/local && \
    make -C builddir && \
    make -C builddir install DESTDIR=/staging && \
    ./scripts/install-dependencies /staging/usr/local/libexec

FROM ${BASE}
RUN dnf install -y \
      fuse3 libseccomp libtalloc attr protobuf-c \
      cryptsetup fakeroot e2fsprogs \
      zlib lzo lz4 xz zstd libarchive \
      curl ca-certificates && \
    dnf clean all
COPY --from=builder /staging/ /
ENV PATH=/usr/local/bin:${PATH}
USER root
CMD ["/bin/bash"]
