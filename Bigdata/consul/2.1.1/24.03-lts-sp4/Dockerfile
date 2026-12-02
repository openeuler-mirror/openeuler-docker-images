ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=2.1.1
ARG GO_VERSION=1.26.11

RUN ARCH=$(uname -m); \
    case "$ARCH" in \
      x86_64) GOARCH=amd64 ;; \
      aarch64) GOARCH=arm64 ;; \
      *) GOARCH="$ARCH" ;; \
    esac; \
    curl -fSL -o /tmp/go.tar.gz https://dl.google.com/go/go${GO_VERSION}.linux-${GOARCH}.tar.gz && \
    tar -C /usr/local -xzf /tmp/go.tar.gz && \
    rm -f /tmp/go.tar.gz

ENV PATH=/usr/local/go/bin:$PATH

RUN curl -fSL -o consul.tar.gz https://github.com/hashicorp/consul/archive/refs/tags/v${VERSION}.tar.gz && \
    tar -zxvf consul.tar.gz && \
    cd consul-${VERSION} && \
    CGO_ENABLED=0 go build -o consul . && \
    cp consul /usr/bin/ && \
    cd .. && \
    rm -rf consul-${VERSION} consul.tar.gz

WORKDIR /usr/bin
EXPOSE 8500 8600
ENTRYPOINT ["consul"]
