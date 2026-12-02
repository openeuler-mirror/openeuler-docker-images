ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=3.6.0
ARG COMMIT=f6a14a59e59960345fc7da9061ec546d39f8ee81

WORKDIR /app
RUN dnf install -y git make cmake gcc gcc-c++ maven golang autoconf automake libtool pkgconf-pkg-config && \
    dnf clean all

RUN git clone -b v${VERSION} --depth 1 https://github.com/cubefs/cubefs.git && \
    cd cubefs && \
    test "$(git rev-parse HEAD)" = "${COMMIT}" && \
    make


FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

COPY --from=builder /app/cubefs/build/bin/* /usr/local/bin/

WORKDIR /usr/local/bin
