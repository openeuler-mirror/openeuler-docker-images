ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=3.6.0
ARG BOWTIE2_VERSION=2.5.5
ARG TARGETARCH

RUN dnf install -y \
      curl unzip && \
    dnf clean all

RUN set -eux; \
    case "${TARGETARCH:-$(uname -m)}" in \
      amd64|x86_64) arch=x86_64; bismark_sha256=5b4030a056a0d091e01601750479ddfa78dfeb53f2c8bb9397ca233979705950; bowtie2_sha256=38472e806f56ed23d32cbe7a7fe1b7260680f892647aa78c2f6882f8f272a026 ;; \
      arm64|aarch64) arch=aarch64; bismark_sha256=180c8e294c98e2dc45a0a871bbec72c39871dc6fefbab71d2ad8c8214f927f31; bowtie2_sha256=d6fd63a46b92308aca32ddcc562f3e7897303ab48656693972a2543bffa07fcc ;; \
      *) echo "unsupported architecture: ${TARGETARCH:-$(uname -m)}" >&2; exit 1 ;; \
    esac; \
    mkdir -p /opt/bismark; \
    case "${arch}" in \
      x86_64) \
        curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 --max-time 600 \
          -o /tmp/bismark.tar.gz \
          "https://github.com/FelixKrueger/Bismark/releases/download/bismark-rust-v${VERSION}/bismark-rust-${VERSION}-linux-${arch}.tar.gz"; \
        echo "${bismark_sha256}  /tmp/bismark.tar.gz" | sha256sum -c -; \
        tar -xzf /tmp/bismark.tar.gz -C /opt/bismark --strip-components=1 ;; \
      aarch64) \
        dnf install -y \
          cargo rust gcc gcc-c++ make \
          git && \
        dnf clean all; \
        curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 --max-time 600 \
          -o /tmp/bismark-src.tar.gz \
          "https://codeload.github.com/FelixKrueger/Bismark/tar.gz/5e831234894684bb9361a73040e5ff3101059146"; \
        echo "${bismark_sha256}  /tmp/bismark-src.tar.gz" | sha256sum -c -; \
        mkdir -p /tmp/bismark-src; \
        tar -xzf /tmp/bismark-src.tar.gz -C /tmp/bismark-src --strip-components=1; \
        BISMARK_SUITE_VERSION="${VERSION}" CARGO_HOME=/tmp/cargo \
          cargo build --release --locked \
            --manifest-path /tmp/bismark-src/rust/Cargo.toml \
            -p bismark --bin bismark \
            --features bismark/rammap-inprocess,bismark/binseq-input; \
        install -m 0755 /tmp/bismark-src/rust/target/release/bismark /opt/bismark/bismark; \
        install -m 0644 /tmp/bismark-src/license.txt /opt/bismark/LICENSE; \
        install -m 0644 /tmp/bismark-src/rust/THIRD-PARTY-NOTICES.md /opt/bismark/THIRD-PARTY-NOTICES.md; \
        rm -rf /tmp/bismark-src /tmp/bismark-src.tar.gz /tmp/cargo ;; \
    esac; \
    curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 --max-time 600 \
      -o /tmp/bowtie2.zip \
      "https://github.com/BenLangmead/bowtie2/releases/download/v${BOWTIE2_VERSION}/bowtie2-${BOWTIE2_VERSION}-linux-${arch}.zip"; \
    echo "${bowtie2_sha256}  /tmp/bowtie2.zip" | sha256sum -c -; \
    mkdir -p /opt/bowtie2 /tmp/bowtie2-extract; \
    unzip -q /tmp/bowtie2.zip -d /tmp/bowtie2-extract; \
    cp /tmp/bowtie2-extract/bowtie2-${BOWTIE2_VERSION}-linux-${arch}/bowtie2* /opt/bowtie2/; \
    curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 --max-time 120 \
      -o /tmp/bismark-canonical-wrapper.sh \
      "https://raw.githubusercontent.com/FelixKrueger/Bismark/bismark-rust-v${VERSION}/docker/bismark-canonical-wrapper.sh"; \
    sed "s|__SUITE_VERSION__|${VERSION}|g" /tmp/bismark-canonical-wrapper.sh > /opt/bismark/bismark-wrapper; \
    chmod 0755 /opt/bismark/bismark-wrapper; \
    rm -rf /tmp/bismark.tar.gz /tmp/bowtie2.zip /tmp/bowtie2-extract /tmp/bismark-canonical-wrapper.sh

FROM ${BASE}
ARG VERSION=3.6.0

RUN dnf install -y \
      perl \
      procps-ng && \
    dnf clean all

COPY --from=builder /opt/bismark /opt/bismark
COPY --from=builder /opt/bowtie2 /opt/bowtie2

RUN set -eux; \
    install -m 0755 /opt/bismark/bismark /usr/local/bin/bismark.bin; \
    install -m 0755 /opt/bismark/bismark-wrapper /usr/local/bin/bismark; \
    for b in deduplicate_bismark bismark_methylation_extractor bismark2bedGraph coverage2cytosine bismark_genome_preparation bam2nuc NOMe_filtering filter_non_conversion methylation_consistency bismark2report bismark2summary; do \
      ln -sf bismark.bin /usr/local/bin/${b}; \
    done; \
    install -m 0755 /opt/bowtie2/bowtie2* /usr/local/bin/; \
    mkdir -p /usr/local/share/bismark; \
    install -m 0644 /opt/bismark/LICENSE /usr/local/share/bismark/LICENSE; \
    install -m 0644 /opt/bismark/THIRD-PARTY-NOTICES.md /usr/local/share/bismark/THIRD-PARTY-NOTICES.md

RUN bismark --version && \
    bowtie2 --version

WORKDIR /data

USER root

CMD ["/bin/bash"]
