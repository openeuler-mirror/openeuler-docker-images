ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=201008

RUN dnf install -y \
      curl ca-certificates \
      tar gzip \
      findutils && \
    dnf clean all && rm -rf /var/cache/dnf

WORKDIR /opt/3d-dna

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o 3d-dna.tar.gz \
      "https://github.com/aidenlab/3d-dna/archive/refs/tags/${VERSION}.tar.gz" && \
    echo "a027963f0b4fc59a24bac38e2ab71e6bcd25f4ad3182f8bdfe1beb37dabaef4b  3d-dna.tar.gz" | sha256sum -c - && \
    tar -xzf 3d-dna.tar.gz --strip-components=1 && \
    rm -f 3d-dna.tar.gz && \
    find /opt/3d-dna -type f \( -name '*.sh' -o -name '*.py' \) -exec chmod 755 {} + && \
    /opt/3d-dna/run-asm-pipeline.sh --help >/dev/null

FROM ${BASE}

ARG VERSION=201008

RUN dnf install -y \
      java-11-openjdk-headless \
      parallel \
      gawk \
      coreutils && \
    dnf clean all && rm -rf /var/cache/dnf

COPY --from=builder /opt/3d-dna /opt/3d-dna
COPY --from=builder /opt/3d-dna/LICENSE /usr/local/share/licenses/3d-dna/LICENSE

ENV PATH=/opt/3d-dna:${PATH}
ENV VERSION=${VERSION}

WORKDIR /workspace
USER root

CMD ["run-asm-pipeline.sh", "--help"]
