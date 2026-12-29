ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=0.9.14

ENV GOPROXY=https://goproxy.cn,https://proxy.golang.org,direct
ENV GOPATH=/tmp/gopath
ENV GOCACHE=/tmp/gocache

RUN dnf install -y \
      golang \
      curl tar gzip ca-certificates \
    && dnf clean all \
    && rm -rf /var/cache/dnf

RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 --max-time 300 \
      -o /tmp/allhic.tar.gz \
      "https://github.com/tanghaibao/allhic/archive/refs/tags/v${VERSION}.tar.gz" \
    && mkdir -p /tmp/allhic \
    && tar -xzf /tmp/allhic.tar.gz -C /tmp/allhic --strip-components=1 \
    && rm -f /tmp/allhic.tar.gz

WORKDIR /tmp/allhic

RUN sed -i "s/Version = \"[^\"]*\"/Version = \"${VERSION}\"/" base.go \
    && go install github.com/gobuffalo/packr/packr@v1.30.1 \
    && "$(go env GOPATH)/bin/packr" \
    && go build -o /usr/local/bin/allhic cmd/main.go

FROM ${BASE}

COPY --from=builder /usr/local/bin/allhic /usr/local/bin/allhic
COPY --from=builder /tmp/allhic/LICENSE /usr/local/share/licenses/allhic/LICENSE
COPY --from=builder /tmp/allhic/tests/simulation /opt/allhic/tests/simulation

WORKDIR /workspace

USER root

ENTRYPOINT ["allhic"]
CMD ["--help"]
