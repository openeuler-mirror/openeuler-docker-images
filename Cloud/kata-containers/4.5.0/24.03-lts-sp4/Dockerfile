ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG TARGETARCH
ARG VERSION=4.5.0
ARG GO_VERSION=1.26.12

WORKDIR /app

RUN dnf install -y curl make git gcc && \
    curl -fSL -o go.tar.gz https://golang.google.cn/dl/go${GO_VERSION}.linux-${TARGETARCH}.tar.gz && \
    tar -xf go.tar.gz -C /usr/local && \
    rm -f go.tar.gz

ENV PATH="/usr/local/go/bin:${PATH}"
ENV GO111MODULE=on

RUN git clone --depth 1 --branch ${VERSION} \
        https://github.com/kata-containers/kata-containers.git && \
    cd kata-containers/src/runtime && \
    make SKIP_GO_VERSION_CHECK=true runtime containerd-shim-v2 monitor && \
    cp kata-runtime containerd-shim-kata-v2 kata-monitor /usr/local/bin/ && \
    cd /app && \
    rm -rf kata-containers && \
    dnf clean all

CMD ["kata-runtime", "--help"]
