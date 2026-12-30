ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=4.4.0
ARG STAR_VERSION=2.7.9a

RUN dnf install -y \
      gcc gcc-c++ gcc-gfortran make cmake patch \
      gsl-devel lapack-devel openblas-devel zlib-devel \
      python3-devel python3-Cython python3-setuptools \
      curl tar gzip && \
    dnf clean all && \
    ln -sf /usr/bin/python3 /usr/bin/python

RUN mkdir -p /tmp/rmats-build && \
    curl -fSL --connect-timeout 60 --retry 5 --retry-delay 5 \
      -o /tmp/rmats-${VERSION}.tar.gz \
      https://github.com/Xinglab/rmats-turbo/archive/refs/tags/v${VERSION}.tar.gz && \
    echo "a47f8667ad0b49d50580b9a70003b52d69da408adaf35662447b549cd301e9d9  /tmp/rmats-${VERSION}.tar.gz" | sha256sum -c - && \
    tar -xzf /tmp/rmats-${VERSION}.tar.gz --strip-components=1 -C /tmp/rmats-build && \
    rm -f /tmp/rmats-${VERSION}.tar.gz

WORKDIR /tmp/rmats-build

COPY aarch64.patch /tmp/aarch64.patch
RUN patch -p1 < /tmp/aarch64.patch && \
    FC=gfortran CC=gcc CXX=g++ make -j"$(nproc)"

RUN mkdir -p /tmp/star-build && \
    curl -fSL --connect-timeout 60 --retry 5 --retry-delay 5 \
      -o /tmp/STAR.tar.gz \
      https://github.com/alexdobin/STAR/archive/refs/tags/${STAR_VERSION}.tar.gz && \
    echo "ff52c9d6daaa9fb7261efa3aa49ef6ce5262aa089b0762a3cbc751e81321050e  /tmp/STAR.tar.gz" | sha256sum -c - && \
    tar -xzf /tmp/STAR.tar.gz --strip-components=1 -C /tmp/star-build && \
    rm -f /tmp/STAR.tar.gz && \
    cd /tmp/star-build/source && \
    case "$(uname -m)" in \
      x86_64) make -j"$(nproc)" STAR ;; \
      *) make -j"$(nproc)" STAR CXXFLAGS_SIMD="" ;; \
    esac

FROM ${BASE}

ARG VERSION=4.4.0

RUN dnf install -y \
      gsl lapack openblas \
      libgfortran libgomp \
      zlib && \
    dnf clean all && \
    ln -sf /usr/bin/python3 /usr/bin/python

COPY --from=builder /tmp/rmats-build/rmats.py /rmats/rmats.py
COPY --from=builder /tmp/rmats-build/cp_with_prefix.py /rmats/cp_with_prefix.py
COPY --from=builder /tmp/rmats-build/*.so /rmats/
COPY --from=builder /tmp/rmats-build/rMATS_C/rMATSexe /rmats/rMATS_C/rMATSexe
COPY --from=builder /tmp/rmats-build/rMATS_P/ /rmats/rMATS_P/
COPY --from=builder /tmp/rmats-build/rMATS_R/ /rmats/rMATS_R/
COPY --from=builder /tmp/rmats-build/LICENSE /rmats/LICENSE
COPY --from=builder /tmp/star-build/source/STAR /usr/local/bin/STAR

WORKDIR /rmats
USER root
CMD ["/bin/bash"]
