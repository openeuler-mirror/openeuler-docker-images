ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder
ARG VERSION=2.2.6
RUN dnf install -y \
      gcc gcc-c++ make cmake patch \
      boost-devel \
      gd-devel \
      perl perl-Log-Log4perl \
      curl tar gzip && \
    dnf clean all
RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o /tmp/gnuplot-5.4.10.tar.gz \
      https://sourceforge.net/projects/gnuplot/files/gnuplot/5.4.10/gnuplot-5.4.10.tar.gz/download && \
    echo "975d8c1cc2c41c7cedc4e323aff035d977feb9a97f0296dd2a8a66d197a5b27c  /tmp/gnuplot-5.4.10.tar.gz" | sha256sum -c - && \
    tar -xzf /tmp/gnuplot-5.4.10.tar.gz -C /tmp && \
    cd /tmp/gnuplot-5.4.10 && \
    ./configure --prefix=/usr/local --with-gd=/usr --without-lua --without-cairo --without-x --disable-wxwidgets --with-qt=no && \
    make -j"$(nproc)" && \
    make install && \
    rm -rf /tmp/gnuplot-5.4.10 /tmp/gnuplot-5.4.10.tar.gz
COPY fix.patch aarch64.patch /tmp/
RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o /tmp/meraculous.tar.gz \
      https://sourceforge.net/projects/meraculous20/files/Meraculous-v${VERSION}.tar.gz/download && \
    echo "c9cf84ed6a7a15544ccff603c740b1b777cbf5b9ebc891a0a69f2c8a3b24e908  /tmp/meraculous.tar.gz" | sha256sum -c - && \
    mkdir -p /tmp/meraculous && \
    tar -xzf /tmp/meraculous.tar.gz -C /tmp/meraculous --strip-components=1 && \
    cd /tmp/meraculous && \
    patch -p1 < /tmp/fix.patch && \
    patch -p1 < /tmp/aarch64.patch && \
    mkdir -p build && cd build && \
    cmake -DCMAKE_INSTALL_PREFIX=/usr/local -DCMAKE_BUILD_TYPE=Release .. && \
    make -j"$(nproc)" && \
    make install && \
    rm -rf /usr/local/etc/meraculous && \
    mkdir -p /usr/local/etc/meraculous && \
    cp /tmp/meraculous/config/meraculous.params.defs /tmp/meraculous/config/meraculous.local.params.defs /usr/local/etc/meraculous/ && \
    rm -rf /tmp/meraculous /tmp/meraculous.tar.gz
FROM ${BASE}
RUN dnf install -y \
      perl perl-Log-Log4perl \
      boost-thread boost-system boost-filesystem \
      gd && \
    dnf clean all
COPY --from=builder /usr/local /usr/local
ENV MERACULOUS_ROOT=/usr/local
ENV PATH=/usr/local/bin:$PATH
WORKDIR /workspace
USER root
CMD ["/bin/bash"]
