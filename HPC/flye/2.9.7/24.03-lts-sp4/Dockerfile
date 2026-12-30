ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=2.9.7
ARG TARGETARCH

RUN dnf install -y \
      gcc gcc-c++ make \
      zlib-devel \
      python3 python3-setuptools \
      curl tar gzip && \
    dnf clean all && \
    rm -rf /var/cache/dnf

RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 --max-time 300 \
      -o /tmp/flye-${VERSION}.tar.gz \
      https://github.com/mikolmogorov/Flye/archive/refs/tags/${VERSION}.tar.gz && \
    mkdir -p /opt/flye-src && \
    tar -xzf /tmp/flye-${VERSION}.tar.gz --strip-components=1 -C /opt/flye-src && \
    rm -f /tmp/flye-${VERSION}.tar.gz

WORKDIR /opt/flye-src

RUN MAKE_ARGS=""; \
    if [ "${TARGETARCH}" = "arm64" ] || [ "$(uname -m)" = "aarch64" ]; then \
      MAKE_ARGS="aarch64=1"; \
    fi && \
    make ${MAKE_ARGS} && \
    python3 setup.py install --prefix=/usr/local --root=/install

FROM ${BASE}

RUN dnf install -y \
      python3 \
      zlib \
      libstdc++ && \
    dnf clean all && \
    rm -rf /var/cache/dnf

COPY --from=builder /install/usr/local/ /usr/local/

WORKDIR /workspace

USER root

CMD ["/bin/bash"]
