ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE}

ARG VERSION=1.23

RUN dnf install -y \
      leveldb leveldb-devel \
      gcc-c++ \
      && dnf clean all

WORKDIR /workspace

CMD ["bash"]
