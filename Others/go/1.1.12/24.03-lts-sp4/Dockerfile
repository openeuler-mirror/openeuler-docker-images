ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG TARGETARCH
ARG LOCAL_PATH=/usr/local

ENV GOPATH=/go
ENV GOTOOLCHAIN=local
ENV GOROOT=/usr/lib/golang
ENV PATH=$GOPATH/bin:$GOROOT/bin:$PATH
ENV JSONITER_VERSION=v1.1.12

RUN set -eux; \
    dnf -y install --setopt=install_weak_deps=False golang; \
    dnf clean all; \
    tmp="$(mktemp -d)"; \
    curl -fSL -o "${tmp}/jsoniter.tar.gz" "https://github.com/json-iterator/go/archive/refs/tags/${JSONITER_VERSION}.tar.gz"; \
    tar -xzf "${tmp}/jsoniter.tar.gz" -C "${tmp}"; \
    mkdir -p "$GOPATH/src/github.com/json-iterator/go"; \
    cp -a "${tmp}/go-${JSONITER_VERSION#v}/." "$GOPATH/src/github.com/json-iterator/go/"; \
    rm -rf "${tmp}"; \
    cd "$GOPATH/src/github.com/json-iterator/go"; \
    go build ./...

RUN mkdir -p "$GOPATH/bin"; \
    chmod -R 1777 "$GOPATH"; \
    dnf clean all

WORKDIR $GOPATH

CMD ["go", "version"]
