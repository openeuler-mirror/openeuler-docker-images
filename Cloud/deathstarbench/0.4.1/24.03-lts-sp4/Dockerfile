ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG TARGETARCH
ARG VERSION=0.4.1

WORKDIR /app

RUN dnf install -y golang git && \
    git clone --depth 1 --branch socialNetwork-${VERSION} \
        https://github.com/delimitrou/DeathStarBench.git && \
    cd DeathStarBench/hotelReservation && \
    CGO_ENABLED=0 GOARCH=${TARGETARCH} GOBIN=/usr/local/bin \
        go install -ldflags="-s -w" -mod=vendor ./cmd/... && \
    cd /app && \
    rm -rf DeathStarBench && \
    dnf remove -y golang git || true && \
    dnf clean all

CMD ["frontend"]
