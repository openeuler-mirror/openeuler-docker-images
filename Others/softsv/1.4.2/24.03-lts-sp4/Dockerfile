ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=1.4.2
ARG BAMTOOLS_VERSION=2.5.3
ARG SEQAN_VERSION=2.0.2

RUN dnf install -y \
      gcc gcc-c++ make cmake patch \
      zlib-devel boost-devel \
      curl ca-certificates unzip bzip2 tar gzip && \
    dnf clean all

WORKDIR /opt/softsv

RUN curl -fSL --connect-timeout 30 --max-time 300 --retry 3 --retry-delay 5 \
      -o SoftSV_${VERSION}.zip \
      "https://sourceforge.net/projects/softsv/files/SoftSV_${VERSION}.zip/download" && \
    unzip -q SoftSV_${VERSION}.zip && \
    rm -f SoftSV_${VERSION}.zip

RUN curl -fSL --connect-timeout 30 --max-time 300 --retry 3 --retry-delay 5 \
      -o /tmp/seqan-library-${SEQAN_VERSION}.tar.bz2 \
      "https://github.com/seqan/seqan/releases/download/seqan-v${SEQAN_VERSION}/seqan-library-${SEQAN_VERSION}.tar.bz2" && \
    mkdir -p /opt/seqan && \
    tar -xjf /tmp/seqan-library-${SEQAN_VERSION}.tar.bz2 --strip-components=1 -C /opt/seqan && \
    rm -f /tmp/seqan-library-${SEQAN_VERSION}.tar.bz2

RUN curl -fSL --connect-timeout 30 --max-time 300 --retry 3 --retry-delay 5 \
      -o /tmp/bamtools-${BAMTOOLS_VERSION}.tar.gz \
      "https://github.com/pezmaster31/bamtools/archive/refs/tags/v${BAMTOOLS_VERSION}.tar.gz" && \
    mkdir -p /opt/bamtools && \
    tar -xzf /tmp/bamtools-${BAMTOOLS_VERSION}.tar.gz --strip-components=1 -C /opt/bamtools && \
    rm -f /tmp/bamtools-${BAMTOOLS_VERSION}.tar.gz && \
    cmake -S /opt/bamtools -B /opt/bamtools/build \
      -DCMAKE_INSTALL_PREFIX=/usr/local \
      -DCMAKE_INSTALL_LIBDIR=lib \
      -DCMAKE_BUILD_TYPE=Release && \
    cmake --build /opt/bamtools/build -j"$(nproc)" && \
    cmake --install /opt/bamtools/build

COPY gcc12-compat.patch /tmp/gcc12-compat.patch

RUN cd /opt/softsv/SoftSV_${VERSION} && \
    patch -p1 < /tmp/gcc12-compat.patch && \
    for src in src/*.cpp; do \
      g++ -I/usr/local/include/bamtools \
          -I/usr/local/include/bamtools/shared \
          -I/opt/seqan/include \
          -O3 -Wall -fmessage-length=0 -std=c++0x \
          -include cmath -include numeric \
          -c "$src" -o "${src%.cpp}.o"; \
    done && \
    g++ -o SoftSV src/*.o \
      -L/usr/local/lib \
      -lboost_program_options -lboost_system -lboost_filesystem \
      -lbamtools -lz

FROM ${BASE}

ARG VERSION=1.4.2

RUN dnf install -y \
      boost-filesystem boost-program-options boost-system boost-atomic \
      zlib libstdc++ libgcc && \
    dnf clean all

COPY --from=builder /opt/softsv/SoftSV_${VERSION}/SoftSV /usr/local/bin/SoftSV
COPY --from=builder /opt/softsv/SoftSV_${VERSION}/example /opt/softsv/example
COPY --from=builder /opt/softsv/SoftSV_${VERSION}/license.txt /usr/local/share/licenses/softsv/license.txt

ENV VERSION=${VERSION}

WORKDIR /workspace
USER root

CMD ["SoftSV", "--help"]
