ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=1.16.0

RUN dnf install -y \
      curl tar gzip \
      golang-1.24 \
    && dnf clean all \
    && rm -rf /var/cache/dnf

ENV GOPATH=/go
ENV GOMODCACHE=/go/pkg/mod
ENV GOTOOLCHAIN=local

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o /tmp/sonic.tar.gz \
      https://github.com/bytedance/sonic/archive/refs/tags/v${VERSION}.tar.gz \
    && mkdir -p /opt/sonic \
    && tar -xzf /tmp/sonic.tar.gz -C /opt/sonic --strip-components=1 \
    && rm -f /tmp/sonic.tar.gz

RUN mkdir -p /tmp/warm \
    && cd /tmp/warm \
    && go mod init warm \
    && go get github.com/bytedance/sonic@v${VERSION} \
    && go mod download all \
    && go build github.com/bytedance/sonic \
    && rm -rf /tmp/warm

FROM ${BASE}

ARG VERSION=1.16.0

RUN dnf install -y \
      golang-1.24 \
    && dnf clean all \
    && rm -rf /var/cache/dnf

COPY --from=builder /go/pkg/mod /go/pkg/mod
COPY --from=builder /opt/sonic /opt/sonic

ENV PATH=/go/bin:${PATH}
ENV GOPATH=/go
ENV GOMODCACHE=/go/pkg/mod
ENV GOTOOLCHAIN=local
ENV CGO_ENABLED=0

WORKDIR /workspace

USER root

CMD ["bash"]
