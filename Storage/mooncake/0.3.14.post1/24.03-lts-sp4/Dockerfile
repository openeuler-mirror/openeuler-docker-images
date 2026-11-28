ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=npu-v0.3.14.post1

RUN dnf install -y --enablerepo=EPOL,everything \
        python3-pip numactl-libs libibverbs && \
    dnf clean all

RUN pip3 install --no-cache-dir \
        mooncake-transfer-engine-npu==${VERSION#npu-v}

CMD ["transfer_engine_bench", "--help"]
