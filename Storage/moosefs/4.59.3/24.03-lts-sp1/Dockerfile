ARG BASE=openeuler/openeuler:24.03-lts-sp1
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=4.59.3

RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

RUN yum install -y --disablerepo=update --disablerepo=debuginfo --disablerepo=source --disablerepo=update-source git make gcc zlib-devel automake autoconf m4 && \
    ln -s /usr/bin/automake /usr/bin/automake-1.20 && \
    ln -s /usr/bin/aclocal /usr/bin/aclocal-1.20 && \
    yum clean all

RUN git clone -b v${VERSION} https://github.com/moosefs/moosefs.git && \
    cd moosefs && \
    ./linux_build.sh
