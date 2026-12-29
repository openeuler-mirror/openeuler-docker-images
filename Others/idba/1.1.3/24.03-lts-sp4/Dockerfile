ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=1.1.3

RUN dnf install -y \
      gcc gcc-c++ make \
      curl tar gzip ca-certificates && \
    dnf clean all

WORKDIR /opt/idba

RUN curl -fSL --connect-timeout 30 --max-time 300 --retry 3 --retry-delay 5 \
      -o idba-${VERSION}.tar.gz \
      "https://github.com/loneknightpy/idba/releases/download/${VERSION}/idba-${VERSION}.tar.gz" && \
    echo "030e24463c6d725c1c202baabf773b605b51e310844fd0f27f4688ecfbae26d0  idba-${VERSION}.tar.gz" | sha256sum -c - && \
    tar -xzf idba-${VERSION}.tar.gz --strip-components=1 && \
    rm -f idba-${VERSION}.tar.gz

RUN sed -i "/scaffold_graph\.BuildEdges();/i\        if (level >= scaffold_graph.num_level())\n            continue;" \
      src/release/idba.cpp src/release/idba_ud.cpp src/release/idba_hybrid.cpp

RUN ./configure CXXFLAGS="-std=gnu++11" && \
    make -j"$(nproc)" && \
    install -m 0755 \
      bin/idba bin/idba_ud bin/idba_hybrid bin/idba_tran \
      bin/fq2fa bin/filterfa bin/raw_n50 bin/split_scaffold \
      bin/sim_reads bin/sim_reads_tran bin/parallel_blat bin/validate_contigs_blat \
      /usr/local/bin/

FROM ${BASE}

ARG VERSION=1.1.3

RUN dnf install -y \
      libgomp libstdc++ libgcc && \
    dnf clean all

COPY --from=builder /usr/local/bin /usr/local/bin

ENV VERSION=${VERSION}

WORKDIR /workspace
USER root

CMD ["idba_ud"]
