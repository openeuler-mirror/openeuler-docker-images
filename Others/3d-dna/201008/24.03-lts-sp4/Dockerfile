ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=201008

RUN dnf install -y \
      curl ca-certificates \
      tar gzip \
      findutils \
      gcc make && \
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

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o /tmp/lastz.tar.gz \
      "https://github.com/lastz/lastz/archive/refs/tags/1.04.22.tar.gz" && \
    echo "4c829603ba4aed7ddf64255b528cd88850e4557382fca29580d3576c25c5054a  /tmp/lastz.tar.gz" | sha256sum -c - && \
    mkdir -p /tmp/lastz && \
    tar -xzf /tmp/lastz.tar.gz --strip-components=1 -C /tmp/lastz && \
    make -C /tmp/lastz/src -f Makefile.warnings lastz && \
    install -m 0755 /tmp/lastz/src/lastz /usr/local/bin/lastz && \
    rm -rf /tmp/lastz /tmp/lastz.tar.gz

FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=201008

RUN dnf install -y \
      java-11-openjdk-headless \
      parallel \
      gawk \
      coreutils && \
    dnf clean all && rm -rf /var/cache/dnf

COPY --from=builder /opt/3d-dna /opt/3d-dna
COPY --from=builder /usr/local/bin/lastz /usr/local/bin/lastz
COPY --from=builder /opt/3d-dna/LICENSE /usr/local/share/licenses/3d-dna/LICENSE

ENV PATH=/opt/3d-dna:${PATH}
ENV VERSION=${VERSION}

WORKDIR /workspace
USER root

CMD ["run-asm-pipeline.sh", "--help"]
