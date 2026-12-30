ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder
ARG VERSION=2.2.0
RUN dnf install -y \
      gcc curl tar gzip && \
    dnf clean all && \
    rm -rf /var/cache/dnf
RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o /tmp/fasttree-${VERSION}.tar.gz \
      https://github.com/morgannprice/fasttree/archive/refs/tags/v${VERSION}.tar.gz && \
    tar -xzf /tmp/fasttree-${VERSION}.tar.gz -C /tmp && \
    cd /tmp/fasttree-${VERSION} && \
    gcc -O3 -fopenmp-simd -funsafe-math-optimizations -march=native -o FastTree FastTree.c -lm && \
    gcc -DOPENMP -O3 -fopenmp -fopenmp-simd -funsafe-math-optimizations -march=native -o FastTreeMP FastTree.c -lm && \
    install -m 0755 FastTree FastTreeMP /usr/local/bin/ && \
    rm -rf /tmp/fasttree-${VERSION} /tmp/fasttree-${VERSION}.tar.gz

FROM ${BASE}
RUN dnf install -y libgomp && \
    dnf clean all && \
    rm -rf /var/cache/dnf
COPY --from=builder /usr/local/bin/FastTree /usr/local/bin/FastTree
COPY --from=builder /usr/local/bin/FastTreeMP /usr/local/bin/FastTreeMP
WORKDIR /workspace
CMD ["/bin/bash"]
