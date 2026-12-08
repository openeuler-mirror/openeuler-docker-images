ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG TARGETARCH
ARG VERSION=1.0.8
ARG GO_VERSION=1.23.7
ARG FLUID_COMMIT=de578cd23c56a83b527ac00586ab1659cf460f68
ARG FLUID_URL=https://github.com/fluid-cloudnative/fluid/archive/refs/tags/v${VERSION}.tar.gz

WORKDIR /app

RUN dnf install -y curl && \
    curl -fSL -o go.tar.gz https://golang.google.cn/dl/go${GO_VERSION}.linux-${TARGETARCH}.tar.gz && \
    tar -xf go.tar.gz -C /usr/local && \
    rm -f go.tar.gz

ENV PATH="/usr/local/go/bin:${PATH}"
ENV CGO_ENABLED=0
ENV GO111MODULE=on

RUN curl -fSL ${FLUID_URL} -o fluid.tar.gz && \
    tar -xzf fluid.tar.gz && \
    cd fluid-${VERSION} && \
    LDFLAGS="-X github.com/fluid-cloudnative/fluid.version=v${VERSION} -X github.com/fluid-cloudnative/fluid.gitCommit=${FLUID_COMMIT} -X github.com/fluid-cloudnative/fluid.gitTag=v${VERSION} -X github.com/fluid-cloudnative/fluid.gitTreeState=clean" && \
    GOARCH=${TARGETARCH} go build -a -ldflags "${LDFLAGS}" -o /usr/local/bin/dataset-controller cmd/dataset/main.go && \
    GOARCH=${TARGETARCH} go build -a -ldflags "${LDFLAGS}" -o /usr/local/bin/fluidapp-controller cmd/fluidapp/main.go && \
    GOARCH=${TARGETARCH} go build -a -ldflags "${LDFLAGS}" -o /usr/local/bin/fluid-webhook cmd/webhook/main.go && \
    GOARCH=${TARGETARCH} go build -a -ldflags "${LDFLAGS}" -o /usr/local/bin/fluid-csi cmd/csi/main.go && \
    cd /app && \
    rm -rf fluid-* fluid.tar.gz && \
    dnf clean all

CMD ["dataset-controller", "start"]
