ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=0.3.34

RUN dnf install -y \
      gcc gcc-gfortran make \
      curl tar \
    && dnf clean all

WORKDIR /usr/src

RUN curl -fSL --connect-timeout 30 --retry 3 \
      -o OpenBLAS-${VERSION}.tar.gz \
      https://github.com/OpenMathLib/OpenBLAS/releases/download/v${VERSION}/OpenBLAS-${VERSION}.tar.gz && \
    echo "cd7e129868320cc2d033afa920e31202dfe0b8066a5b66661900ccc0f197dfed  OpenBLAS-${VERSION}.tar.gz" | sha256sum -c - && \
    tar -xzf OpenBLAS-${VERSION}.tar.gz && \
    cd OpenBLAS-${VERSION} && \
    if [ "$(uname -m)" = "x86_64" ]; then TARGET=NEHALEM; else TARGET=ARMV8; fi && \
    make -j$(nproc) TARGET=${TARGET} DYNAMIC_ARCH=1 NO_SME=1 PREFIX=/usr/local && \
    make install TARGET=${TARGET} DYNAMIC_ARCH=1 NO_SME=1 PREFIX=/usr/local && \
    rm -rf /usr/src/OpenBLAS-${VERSION} /usr/src/OpenBLAS-${VERSION}.tar.gz

FROM ${BASE}

RUN dnf install -y \
      gcc gcc-gfortran \
    && dnf clean all

COPY --from=builder /usr/local /usr/local

RUN echo /usr/local/lib > /etc/ld.so.conf.d/openblas.conf && ldconfig

WORKDIR /workspace
USER root

CMD ["bash"]
