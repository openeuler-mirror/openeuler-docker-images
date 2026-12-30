ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM $BASE AS builder
ARG VERSION=1.5
RUN dnf install -y \
      gcc-c++ cmake make \
      boost-devel zlib-devel \
      curl ca-certificates tar && \
    dnf clean all
RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o /tmp/bayestyper-${VERSION}.tar.gz \
      https://github.com/bioinformatics-centre/BayesTyper/archive/refs/tags/v${VERSION}.tar.gz && \
    mkdir -p /build/bayestyper && \
    tar -xzf /tmp/bayestyper-${VERSION}.tar.gz -C /build/bayestyper --strip-components=1 && \
    rm -f /tmp/bayestyper-${VERSION}.tar.gz
RUN mkdir -p /build/bayestyper/build && \
    cd /build/bayestyper/build && \
    cmake .. && \
    make -j"$(nproc)"

FROM $BASE
RUN dnf install -y \
      boost-filesystem boost-iostreams boost-program-options \
      boost-serialization boost-system zlib && \
    dnf clean all
COPY --from=builder /build/bayestyper/bin/bayesTyper /usr/local/bin/bayesTyper
COPY --from=builder /build/bayestyper/bin/bayesTyperTools /usr/local/bin/bayesTyperTools
WORKDIR /workspace
USER root
CMD ["/bin/bash"]
