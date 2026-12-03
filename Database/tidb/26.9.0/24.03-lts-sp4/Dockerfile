ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM $BASE AS builder
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=26.9.0
ARG TARGETARCH
RUN yum install -y make gcc git && \
    curl -fSL -o go.tar.gz https://golang.google.cn/dl/go1.25.14.linux-${TARGETARCH}.tar.gz && \
    tar -xvf go.tar.gz -C /usr/local
ENV PATH="/usr/local/go/bin:${PATH}"
RUN git clone -b v${VERSION} https://github.com/pingcap/tidb.git && \
    cd tidb && \
    make server

# use distroless image as base
FROM openeuler/distroless-base:2.38-oe2403lts
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)
COPY --from=builder /tidb/bin/tidb-server /tidb-server
WORKDIR /
EXPOSE 4000
ENTRYPOINT [ "/tidb-server" ]
