ARG BASE=openeuler/openeuler:24.03-lts-sp5
FROM ${BASE}

RUN dnf install -y \
      gcc g++ libgcc libatomic \
      binutils binutils-devel make cmake \
      openssl-devel libzstd-devel ncurses-devel \
      python3-devel python3-setuptools python-wheel \
      texinfo libstdc++-static \
      libasan libubsan liblsan && \
    dnf clean all

CMD ["bash"]
