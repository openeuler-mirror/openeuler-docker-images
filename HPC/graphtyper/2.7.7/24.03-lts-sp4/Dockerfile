ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=2.7.7
ARG TARGETARCH

RUN dnf install -y \
        git ca-certificates \
        gcc gcc-c++ make cmake \
        autoconf automake libtool perl \
        zlib-devel bzip2-devel xz-devel \
        libstdc++-static && \
    dnf clean all && rm -rf /var/cache/dnf

RUN for attempt in 1 2 3; do \
        git -c http.lowSpeedLimit=1000 -c http.lowSpeedTime=30 clone --recursive --branch v${VERSION} https://github.com/DecodeGenetics/graphtyper.git /usr/src/graphtyper && break; \
        rm -rf /usr/src/graphtyper; \
        if [ "${attempt}" = "3" ]; then exit 1; fi; \
    done

RUN cd /usr/src/graphtyper && \
    mkdir -p release-build && \
    cd release-build && \
    if [ "${TARGETARCH}" = "arm64" ]; then \
        cmake .. -DCMAKE_BUILD_TYPE=Release -Dpaw_BUILD_FLAGS="-DCMAKE_CXX_FLAGS_ARCH=-march=native"; \
    else \
        cmake .. -DCMAKE_BUILD_TYPE=Release; \
    fi && \
    make -j4 graphtyper && \
    install -m 0755 bin/graphtyper /usr/local/bin/graphtyper

FROM ${BASE}

RUN dnf install -y \
        zlib bzip2-libs xz-libs && \
    dnf clean all && rm -rf /var/cache/dnf

COPY --from=builder /usr/local/bin/graphtyper /usr/local/bin/graphtyper

WORKDIR /workspace
USER root
CMD ["/bin/bash"]
