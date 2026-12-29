ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=9.0.0

RUN dnf install -y \
      gcc make \
      gsl-devel openblas-devel \
      curl ca-certificates && \
    dnf clean all && \
    rm -rf /var/cache/dnf

RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o /tmp/eig-${VERSION}.tar.gz \
      https://github.com/DReichLab/EIG/archive/refs/tags/v${VERSION}.tar.gz && \
    echo "6b9535115f3f37045a721a9ec630b39eec4d4e84fba8b4a753731a284ff05587  /tmp/eig-${VERSION}.tar.gz" | sha256sum -c - && \
    mkdir -p /build/EIG && \
    tar -xzf /tmp/eig-${VERSION}.tar.gz -C /build/EIG --strip-components=1 && \
    rm -f /tmp/eig-${VERSION}.tar.gz

RUN make -C /build/EIG/src -j"$(nproc)" CFLAGS="-fcommon" install

FROM ${BASE}

RUN dnf install -y \
      gsl openblas perl && \
    dnf clean all && \
    rm -rf /var/cache/dnf

COPY --from=builder /build/EIG/bin /opt/eigensoft/bin

ENV PATH=/opt/eigensoft/bin:$PATH
WORKDIR /workspace
USER root
CMD ["/bin/bash"]
