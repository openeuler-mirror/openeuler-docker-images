ARG BASE=openeuler/openeuler:24.03-lts-sp3
FROM ${BASE} AS builder
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=1.0.1

RUN dnf install -y \
      gcc-c++ make \
      gsl-devel openblas-devel zlib-devel \
      curl ca-certificates tar gzip && \
    dnf clean all

WORKDIR /opt/gemma

RUN curl -fSL --connect-timeout 30 --max-time 300 --retry 3 --retry-delay 5 \
      -o gemma.tar.gz \
      "https://github.com/genetics-statistics/GEMMA/archive/refs/tags/v${VERSION}.tar.gz" && \
    tar -xzf gemma.tar.gz --strip-components=1 && \
    rm -f gemma.tar.gz && \
    make -j"$(nproc)" OPENBLAS_INCLUDE_PATH=/usr/include/openblas && \
    install -Dm755 bin/gemma /usr/local/bin/gemma

FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=1.0.1

RUN dnf install -y \
      gsl openblas zlib && \
    dnf clean all

COPY --from=builder /usr/local/bin/gemma /usr/local/bin/gemma
COPY --from=builder /opt/gemma/LICENSE /usr/local/share/licenses/gemma/LICENSE

ENV VERSION=${VERSION}

WORKDIR /workspace
USER root

CMD ["gemma", "--version"]
