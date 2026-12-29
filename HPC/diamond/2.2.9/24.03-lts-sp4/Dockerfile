ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=2.2.9
ARG TARGETARCH

RUN dnf install -y \
      curl ca-certificates && \
    dnf clean all && \
    rm -rf /var/cache/dnf

RUN case "${TARGETARCH}" in \
      amd64) \
        DIAMOND_ASSET="diamond-linux64.tar.gz" && \
        DIAMOND_SHA256="cb0cf1a14b7254e624934a247665605b7d73991c83319337b36c5a827b1d6622" && \
        curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
          -o /tmp/${DIAMOND_ASSET} \
          https://github.com/bbuchfink/diamond/releases/download/v${VERSION}/${DIAMOND_ASSET} && \
        echo "${DIAMOND_SHA256}  /tmp/${DIAMOND_ASSET}" | sha256sum -c - && \
        mkdir -p /staging/usr/local/bin && \
        tar -xzf /tmp/${DIAMOND_ASSET} -C /staging/usr/local/bin diamond && \
        chmod 0755 /staging/usr/local/bin/diamond && \
        rm -f /tmp/${DIAMOND_ASSET} ;; \
      arm64) \
        dnf install -y \
          gcc gcc-c++ cmake make \
          zlib-devel sqlite-devel && \
        dnf clean all && \
        rm -rf /var/cache/dnf && \
        curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
          -o /tmp/diamond-src.tar.gz \
          https://github.com/bbuchfink/diamond/archive/refs/tags/v${VERSION}.tar.gz && \
        mkdir -p /tmp/diamond-src /staging/usr/local/bin && \
        tar -xzf /tmp/diamond-src.tar.gz -C /tmp/diamond-src --strip-components=1 && \
        cmake -S /tmp/diamond-src -B /tmp/diamond-build -DCMAKE_BUILD_TYPE=Release && \
        cmake --build /tmp/diamond-build --config Release -j "$(nproc)" && \
        install -m 0755 /tmp/diamond-build/diamond /staging/usr/local/bin/diamond && \
        rm -rf /tmp/diamond-src /tmp/diamond-build /tmp/diamond-src.tar.gz ;; \
      *) echo "Unsupported architecture: ${TARGETARCH}" >&2; exit 1 ;; \
    esac

FROM ${BASE}

COPY --from=builder /staging/usr/local/bin/diamond /usr/local/bin/diamond

ENV PATH=/usr/local/bin:${PATH}

WORKDIR /workspace

USER root

CMD ["/bin/bash"]
