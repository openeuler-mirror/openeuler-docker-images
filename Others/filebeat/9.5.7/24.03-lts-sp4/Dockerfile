ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=9.5.7
ARG TARGETARCH
ARG BUILDARCH
ARG GO_VERSION=1.26.10

RUN dnf install -y make gcc-c++ python3 wget \
    && dnf clean all \
    && rm -rf /var/cache/dnf

WORKDIR /opt

RUN if [ "$TARGETARCH" = "amd64" ]; then \
      BUILDARCH="amd64"; \
    elif [ "$TARGETARCH" = "arm64" ]; then \
      BUILDARCH="arm64"; \
    fi; \
    wget https://go.dev/dl/go${GO_VERSION}.linux-${BUILDARCH}.tar.gz \
    && tar -C /usr/local -xzf go${GO_VERSION}.linux-${BUILDARCH}.tar.gz \
    && rm -f go${GO_VERSION}.linux-${BUILDARCH}.tar.gz

ENV PATH=/usr/local/go/bin:$PATH

RUN wget https://github.com/elastic/beats/archive/refs/tags/v${VERSION}.tar.gz \
    && tar -zxvf v${VERSION}.tar.gz \
    && rm -f v${VERSION}.tar.gz

WORKDIR /opt/beats-${VERSION}/filebeat

RUN make -j \
    && mv filebeat /usr/local/bin/

FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

COPY --from=builder /usr/local/bin/filebeat /usr/local/bin/filebeat

CMD ["filebeat", "--help"]
