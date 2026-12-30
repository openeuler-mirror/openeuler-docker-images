ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder
ARG VERSION=1.0.0
RUN dnf install -y \
      gcc gcc-c++ make \
      java-11-openjdk-devel \
      curl tar gzip && \
    dnf clean all
RUN curl -fSL --connect-timeout 60 --retry 5 --retry-delay 5 \
      -o /tmp/mcscanx-${VERSION}.tar.gz \
      https://github.com/wyp1125/MCScanX/archive/refs/tags/v${VERSION}.tar.gz && \
    mkdir -p /opt/mcscanx && \
    tar -xzf /tmp/mcscanx-${VERSION}.tar.gz --strip-components=1 -C /opt/mcscanx && \
    rm -f /tmp/mcscanx-${VERSION}.tar.gz
WORKDIR /opt/mcscanx
RUN make

FROM ${BASE}
ARG VERSION=1.0.0
RUN dnf install -y \
      java-11-openjdk-headless \
      perl && \
    dnf clean all
COPY --from=builder /opt/mcscanx /opt/mcscanx
ENV PATH=/opt/mcscanx:/opt/mcscanx/downstream_analyses:$PATH \
    MCScanX_HOME=/opt/mcscanx
WORKDIR /workspace
USER root
CMD ["/bin/bash"]
