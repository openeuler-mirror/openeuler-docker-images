ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM $BASE AS builder
ARG VERSION=2.6.1
RUN yum install -y \
        gcc gcc-c++ make \
        curl tar gzip && \
    yum clean all && rm -rf /var/cache/yum
RUN curl -fSL --connect-timeout 30 --retry 3 -o /tmp/primer3-${VERSION}.tar.gz \
        https://github.com/primer3-org/primer3/archive/refs/tags/v${VERSION}.tar.gz && \
    tar -xzf /tmp/primer3-${VERSION}.tar.gz -C /tmp && \
    make -C /tmp/primer3-${VERSION}/src -j$(nproc) && \
    make -C /tmp/primer3-${VERSION}/src PREFIX=/usr/local install && \
    rm -rf /tmp/primer3-${VERSION} /tmp/primer3-${VERSION}.tar.gz

FROM $BASE
COPY --from=builder /usr/local/bin/ /usr/local/bin/
WORKDIR /workspace
CMD ["/bin/bash"]
