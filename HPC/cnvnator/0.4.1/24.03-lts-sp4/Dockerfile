ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=0.4.1
ARG ROOT_VERSION=6.42.02
ARG SAMTOOLS_VERSION=1.13

RUN dnf install -y \
      git make cmake gcc gcc-c++ binutils \
      openssl-devel python3-devel \
      libX11-devel libXpm-devel libXft-devel libXext-devel \
      pcre-devel pcre2-devel readline-devel libxml2-devel \
      libuuid-devel zlib-devel freetype-devel \
      zstd-devel giflib-devel libjpeg-turbo-devel lz4-devel \
      bzip2-devel xz-devel libcurl-devel \
      perl which && \
    dnf clean all

RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 --max-time 1800 \
      -o /tmp/root.tar.gz \
      https://github.com/root-project/root/archive/refs/tags/v$(echo "${ROOT_VERSION}" | tr '.' '-').tar.gz && \
    mkdir -p /root-src && \
    tar -xzf /tmp/root.tar.gz -C /root-src --strip-components=1 && \
    rm -f /tmp/root.tar.gz && \
    cmake -S /root-src -B /root-build \
          -DCMAKE_INSTALL_PREFIX=/opt/root \
          -DCMAKE_BUILD_TYPE=Release \
          -DCMAKE_CXX_STANDARD=17 \
          -Dgminimal=ON -Dpyroot=ON \
          -Dtesting=OFF -Droottest=OFF \
          -Dbuiltin_xxhash=ON \
          -Dbuiltin_nlohmannjson=ON && \
    cmake --build /root-build -- -j$(nproc) && \
    cmake --install /root-build && \
    rm -rf /root-src /root-build

ENV ROOTSYS=/opt/root
ENV PATH=${ROOTSYS}/bin:${PATH}
ENV LD_LIBRARY_PATH=${ROOTSYS}/lib

RUN mkdir -p /opt/cnvnator-src && \
    cd /opt/cnvnator-src && \
    curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 --max-time 600 \
      -o samtools.tar.bz2 \
      https://github.com/samtools/samtools/releases/download/${SAMTOOLS_VERSION}/samtools-${SAMTOOLS_VERSION}.tar.bz2 && \
    mkdir samtools && \
    tar -xjf samtools.tar.bz2 -C samtools --strip-components=1 && \
    rm -f samtools.tar.bz2 && \
    cd samtools && \
    ./configure --prefix=/usr/local && \
    make -j$(nproc) && \
    make install && \
    cd /opt/cnvnator-src && \
    curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 --max-time 600 \
      -o cnvnator.tar.gz \
      https://github.com/abyzovlab/CNVnator/archive/refs/tags/v${VERSION}.tar.gz && \
    mkdir cnvnator && \
    tar -xzf cnvnator.tar.gz -C cnvnator --strip-components=1 && \
    rm -f cnvnator.tar.gz && \
    cd cnvnator && \
    ln -s /opt/cnvnator-src/samtools samtools && \
    sed -i 's/-D_GLIBCXX_USE_CXX11_ABI=0 -std=c++11/-std=c++17 -include set -include TKey.h/' Makefile && \
    make -j$(nproc)

FROM ${BASE}

ARG VERSION=0.4.1

RUN dnf install -y \
      freetype libX11 libXpm libXft libXext fontconfig libpng \
      libxml2 pcre2 zlib lz4 bzip2 xz-libs zstd \
      openssl-libs readline libcurl \
      perl samtools python3-numpy python3-matplotlib && \
    dnf clean all

RUN mkdir -p /opt/cnvnator && \
    ln -sf /usr/bin/python3 /usr/local/bin/python

COPY --from=builder /opt/root /opt/root
COPY --from=builder /opt/cnvnator-src/cnvnator/cnvnator /usr/local/bin/cnvnator
COPY --from=builder /opt/cnvnator-src/cnvnator/cnvnator2VCF.pl /usr/local/bin/
COPY --from=builder /opt/cnvnator-src/cnvnator/plotbaf.py /usr/local/bin/
COPY --from=builder /opt/cnvnator-src/cnvnator/plotrdbaf.py /usr/local/bin/
COPY --from=builder /opt/cnvnator-src/cnvnator/plotcircular.py /usr/local/bin/
COPY --from=builder /opt/cnvnator-src/cnvnator/callbaf.py /usr/local/bin/
COPY --from=builder /opt/cnvnator-src/cnvnator/pytools /opt/cnvnator/pytools
COPY --from=builder /opt/cnvnator-src/cnvnator/license.rtf /opt/cnvnator/license.rtf

ENV ROOTSYS=/opt/root
ENV PATH=/opt/root/bin:${PATH}
ENV LD_LIBRARY_PATH=/opt/root/lib
ENV PYTHONPATH=/opt/root/lib:/opt/cnvnator

USER root
WORKDIR /workspace
CMD ["/bin/bash"]
