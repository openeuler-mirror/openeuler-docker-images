ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} as BUILDER
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)
ARG VERSION=2.42.9000

RUN dnf update -y && \
    dnf install -y \
    bison \
    gcc \
    gcc-c++ \
    git \
    make \
    && dnf clean all \
    && rm -rf /var/cache/dnf/*

WORKDIR /opt

RUN git clone --depth 1 --branch glibc-${VERSION} https://github.com/bminor/glibc glibc-${VERSION}

WORKDIR /opt/glibc-${VERSION}/build

RUN ../configure --prefix=/usr/local/glibc --disable-werror && \
    make -j$(nproc) && \
    make install

FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)
COPY --from=BUILDER /usr/local/glibc /usr/local/glibc
WORKDIR /usr/local/glibc
CMD ["./bin/ldd", "--version"]
