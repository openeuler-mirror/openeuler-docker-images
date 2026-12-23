ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG TARGETARCH
ARG VERSION=1.15.0

WORKDIR /app

RUN dnf install -y curl && \
    curl -fSL -o go.tar.gz https://golang.google.cn/dl/go1.25.14.linux-${TARGETARCH}.tar.gz && \
    tar -xf go.tar.gz -C /usr/local && rm -f go.tar.gz

ENV PATH="/usr/local/go/bin:${PATH}"
ENV CGO_ENABLED=0
ENV GO111MODULE=on

RUN curl -fSL https://github.com/klauspost/reedsolomon/archive/refs/tags/v${VERSION}.tar.gz \
        -o reedsolomon.tar.gz && \
    tar -xzf reedsolomon.tar.gz && \
    cd reedsolomon-${VERSION} && \
    GOARCH=${TARGETARCH} go build -ldflags="-s -w" \
        -o /usr/local/bin/simple-encoder ./examples/simple-encoder.go && \
    GOARCH=${TARGETARCH} go build -ldflags="-s -w" \
        -o /usr/local/bin/simple-decoder ./examples/simple-decoder.go && \
    GOARCH=${TARGETARCH} go build -ldflags="-s -w" \
        -o /usr/local/bin/stream-encoder ./examples/stream-encoder.go && \
    GOARCH=${TARGETARCH} go build -ldflags="-s -w" \
        -o /usr/local/bin/stream-decoder ./examples/stream-decoder.go && \
    cd /app && rm -rf reedsolomon-${VERSION} reedsolomon.tar.gz && \
    dnf clean all

CMD ["simple-encoder", "--help"]
