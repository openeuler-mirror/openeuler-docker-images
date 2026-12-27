ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=1.0.0

RUN dnf install -y \
      gcc-c++ make \
      gsl-devel openblas-devel zlib-devel \
      curl ca-certificates tar gzip && \
    dnf clean all

WORKDIR /opt/gemma

RUN curl -fSL --connect-timeout 30 --max-time 300 --retry 3 --retry-delay 5 \
      -o gemma.tar.gz \
      "https://github.com/genetics-statistics/GEMMA/archive/refs/tags/v${VERSION}.tar.gz" && \
    tar -xzf gemma.tar.gz --strip-components=1 && \
    rm -f gemma.tar.gz && \
    make -j"$(nproc)" OPENBLAS_INCLUDE_PATH=/usr/include/openblas && \
    install -Dm755 bin/gemma /usr/local/bin/gemma

FROM ${BASE}

ARG VERSION=1.0.0

RUN dnf install -y \
      gsl openblas zlib && \
    dnf clean all

COPY --from=builder /usr/local/bin/gemma /usr/local/bin/gemma
COPY --from=builder /opt/gemma/LICENSE /usr/local/share/licenses/gemma/LICENSE

ENV VERSION=${VERSION}

WORKDIR /workspace
USER root

CMD ["gemma", "--version"]
