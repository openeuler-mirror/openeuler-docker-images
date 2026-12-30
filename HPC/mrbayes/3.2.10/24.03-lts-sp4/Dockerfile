ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder
ARG VERSION=3.2.10
RUN dnf install -y \
      gcc make \
      readline-devel \
      curl tar && \
    dnf clean all
WORKDIR /usr/src/mrbayes
RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 --max-time 600 \
      -o mrbayes-${VERSION}.tar.gz \
      https://github.com/NBISweden/MrBayes/releases/download/v${VERSION}/mrbayes-${VERSION}.tar.gz && \
    echo "68e8e0091c75e377ae95176514ef930638bcec64a65452e7018c070ea4645554  mrbayes-${VERSION}.tar.gz" | sha256sum -c - && \
    tar -xzf mrbayes-${VERSION}.tar.gz --strip-components=1 && \
    rm -f mrbayes-${VERSION}.tar.gz && \
    ./configure --prefix=/usr/local --disable-doc && \
    make -j"$(nproc)" && \
    make install

FROM ${BASE}
COPY --from=builder /usr/local/bin/mb /usr/local/bin/mb
COPY --from=builder /usr/local/share/doc/mrbayes /usr/local/share/doc/mrbayes
COPY --from=builder /usr/local/share/examples/mrbayes /usr/local/share/examples/mrbayes
WORKDIR /workspace
USER root
CMD ["/bin/bash"]
