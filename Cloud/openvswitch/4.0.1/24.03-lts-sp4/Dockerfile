ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)
ARG VERSION=4.0.1

RUN dnf install -y wget git gcc make autoconf automake libtool \
    openssl-devel libcap-ng-devel unbound-devel nmap-ncat net-tools \
    graphviz clang python3-flake8 python3-pip \
    && dnf clean all \
    && rm -rf /var/cache/dnf

WORKDIR /opt

RUN wget https://ftp.gnu.org/gnu/groff/groff-1.23.0.tar.gz \
    && tar -xf groff-1.23.0.tar.gz \
    && rm -f groff-1.23.0.tar.gz \
    && cp groff-1.23.0/tmac/en.tmac /usr/share/groff/1.23.0/tmac/ \
    && rm -rf groff-1.23.0

RUN wget https://github.com/openvswitch/ovs/archive/refs/tags/v${VERSION}.tar.gz \
    && tar -zxvf v${VERSION}.tar.gz \
    && rm -f v${VERSION}.tar.gz

WORKDIR /opt/ovs-${VERSION}

RUN ./boot.sh \
    && ./configure \
    && make -j \
    && make install

CMD ["ovs-vsctl", "--help"]
