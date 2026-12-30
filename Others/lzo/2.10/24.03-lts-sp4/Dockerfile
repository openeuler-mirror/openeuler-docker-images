ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=2.10

RUN dnf install -y --downloadonly --downloaddir=/rpms \
      lzo-${VERSION} lzo-devel-${VERSION} lzo-minilzo-${VERSION} && \
    dnf clean all

FROM ${BASE}

ARG VERSION=2.10

COPY --from=builder /rpms /rpms

RUN dnf install -y /rpms/*.rpm && \
    dnf clean all && \
    rm -rf /rpms /var/cache/dnf

USER root

CMD ["bash"]
