ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE}

ARG VERSION=6.3.0

RUN dnf install -y \
      gmp-devel \
      gmp-c++ \
      pkgconf \
    && dnf clean all \
    && rm -rf /var/cache/dnf \
    && test "$(pkg-config --modversion gmp)" = "${VERSION}"

ENV VERSION=${VERSION}

USER root

CMD ["bash"]
