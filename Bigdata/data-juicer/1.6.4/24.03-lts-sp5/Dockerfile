ARG BASE=openeuler/openeuler:24.03-lts-sp5
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=1.6.4

RUN dnf install -y python3-pip python3-devel gcc-c++ make \
    && dnf clean all

RUN pip3 install --no-cache-dir -i https://pypi.tuna.tsinghua.edu.cn/simple py-data-juicer==${VERSION} "jsonargparse[signatures]<5" \
    || pip3 install --no-cache-dir -i https://pypi.org/simple py-data-juicer==${VERSION} "jsonargparse[signatures]<5"

CMD ["/bin/bash"]
