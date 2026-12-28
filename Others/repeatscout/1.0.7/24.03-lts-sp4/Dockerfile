ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=1.0.7

RUN dnf install -y \
      gcc make \
      curl tar gzip \
    && dnf clean all \
    && rm -rf /var/cache/dnf

WORKDIR /opt

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o RepeatScout-${VERSION}.tar.gz \
      https://github.com/Dfam-consortium/RepeatScout/archive/refs/tags/v${VERSION}.tar.gz \
    && tar -zxf RepeatScout-${VERSION}.tar.gz \
    && rm RepeatScout-${VERSION}.tar.gz

WORKDIR /opt/RepeatScout-${VERSION}

RUN make -j$(nproc) CFLAGS="-O3 -Wall -fsigned-char"

FROM ${BASE}

ARG VERSION=1.0.7

RUN dnf install -y \
      ca-certificates \
    && dnf clean all \
    && rm -rf /var/cache/dnf

COPY --from=builder /opt/RepeatScout-${VERSION}/RepeatScout /usr/local/bin/RepeatScout
COPY --from=builder /opt/RepeatScout-${VERSION}/build_lmer_table /usr/local/bin/build_lmer_table
COPY --from=builder /opt/RepeatScout-${VERSION}/LICENSE /usr/local/share/licenses/repeatscout/LICENSE

USER root

CMD ["bash"]
