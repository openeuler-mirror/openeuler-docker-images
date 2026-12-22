ARG BASE=openeuler/openeuler:24.03-lts-sp4

FROM ${BASE} AS builder

ARG VERSION=4.5.2
ARG TARGETARCH

WORKDIR /opt

RUN case "${TARGETARCH}" in \
      amd64) ARCH=x86_64 ;; \
      arm64) ARCH=aarch64 ;; \
      *) echo "Unsupported architecture: ${TARGETARCH}" >&2; exit 1 ;; \
    esac && \
    curl -fSL --connect-timeout 30 --retry 3 -o "cmake-${VERSION}-linux-${ARCH}.tar.gz" \
      "https://github.com/Kitware/CMake/releases/download/v${VERSION}/cmake-${VERSION}-linux-${ARCH}.tar.gz" && \
    curl -fSL --connect-timeout 30 --retry 3 -o SHA-256.txt \
      "https://github.com/Kitware/CMake/releases/download/v${VERSION}/cmake-${VERSION}-SHA-256.txt" && \
    grep "  cmake-${VERSION}-linux-${ARCH}.tar.gz$" SHA-256.txt | sha256sum -c - && \
    mkdir -p /opt/cmake && \
    tar -zxf "cmake-${VERSION}-linux-${ARCH}.tar.gz" -C /opt/cmake --strip-components=1 && \
    rm -f "cmake-${VERSION}-linux-${ARCH}.tar.gz" SHA-256.txt

FROM ${BASE}

ARG VERSION=4.5.2

COPY --from=builder /opt/cmake /usr/local

ENV PATH=/usr/local/bin:${PATH}

USER root

CMD ["cmake", "--version"]
