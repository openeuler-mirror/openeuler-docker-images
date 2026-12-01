ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS BUILDER
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)
ARG VERSION=1.36.1

RUN dnf install -y gcc make wget findutils diffutils \
    && dnf clean all \
    && rm -rf /var/cache/dnf

RUN wget https://busybox.net/downloads/busybox-${VERSION}.tar.bz2 \
    && echo "b8cc24c9574d809e7279c3be349795c5d5ceb6fdf19ca709f80cde50e47de314  busybox-${VERSION}.tar.bz2" | sha256sum -c - \
    && tar -jxvf busybox-${VERSION}.tar.bz2 \
    && cd busybox-${VERSION} \
    && make defconfig \
    && make CONFIG_PREFIX=/usr/local/busybox install

FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)
COPY --from=BUILDER /usr/local/busybox /usr/local/busybox
ENV PATH /usr/local/busybox/bin:$PATH

CMD ["busybox"]
