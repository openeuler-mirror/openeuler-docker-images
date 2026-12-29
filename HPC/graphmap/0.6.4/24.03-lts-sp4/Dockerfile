ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=0.6.4
ARG SSE2NEON_COMMIT=92f6de174717aef09033ad21568d5bb9e5470404
ARG SSE2NEON_SHA256=78632498a57bf7e080e84cb8d74c47ce93b204cece77eab79de2908eb8bc92ed

RUN dnf install -y \
      gcc gcc-c++ libstdc++-static make \
      git patch \
      zlib-devel \
      curl ca-certificates && \
    dnf clean all && rm -rf /var/cache/dnf

RUN for i in 1 2 3; do \
      git -c http.lowSpeedLimit=1000 -c http.lowSpeedTime=30 clone \
        --branch v${VERSION} --recurse-submodules \
        https://github.com/lbcb-sci/graphmap2.git /build/graphmap2 && break; \
      rm -rf /build/graphmap2; \
      sleep 5; \
    done && \
    test -d /build/graphmap2/.git

COPY aarch64.patch /build/aarch64.patch
RUN cd /build/graphmap2 && \
    patch -p1 < /build/aarch64.patch && \
    curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o /build/graphmap2/src/ksw2/sse2neon.h \
      https://raw.githubusercontent.com/DLTcollab/sse2neon/${SSE2NEON_COMMIT}/sse2neon.h && \
    echo "${SSE2NEON_SHA256}  /build/graphmap2/src/ksw2/sse2neon.h" | sha256sum -c - && \
    make -j$(nproc) && \
    install -m 0755 bin/Linux-x64/graphmap2 /usr/local/bin/graphmap2

FROM ${BASE}

RUN dnf install -y \
      libgomp \
      zlib && \
    dnf clean all && rm -rf /var/cache/dnf

COPY --from=builder /usr/local/bin/graphmap2 /usr/local/bin/graphmap2

WORKDIR /workspace

USER root

CMD ["/bin/bash"]
