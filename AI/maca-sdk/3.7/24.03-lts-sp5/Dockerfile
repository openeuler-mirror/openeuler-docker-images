FROM openeuler/openeuler:24.03-lts-sp5

ARG TARGETPLATFORM
ARG VERSION=3.7.2.0
ENV SDK_VERSION=${VERSION}

RUN dnf install -y \
      util-linux xz \
      make gcc gcc-c++ && \
    GCC_LIBDIR="$(dirname "$(gcc -print-libgcc-file-name)")" && \
    for f in crtbegin.o crtend.o libgcc.a libgcc_eh.a libgcc_s.so libstdc++.so; do \
      [ -e "/usr/lib64/$f" ] || ln -s "${GCC_LIBDIR}/$f" "/usr/lib64/$f"; \
    done && \
    dnf clean all

COPY EUR.repo /etc/yum.repos.d/maca-sdk.repo

RUN ARCH=$(case "${TARGETPLATFORM}" in \
        "linux/amd64") echo "x86_64" ;; \
        "linux/arm64") echo "aarch64" ;; \
        *) echo "Unsupported TARGETPLATFORM: ${TARGETPLATFORM}" >&2; exit 1 ;; \
    esac) && \
    dnf makecache --refresh && \
    dnf install -y --allowerasing maca-sdk-${ARCH} && \
    dnf clean all

ENTRYPOINT ["/bin/bash"]
