ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=1.16.1

RUN dnf install -y python3 python3-pip && \
    dnf clean all && rm -rf /var/cache/dnf

RUN pip3 install --no-cache-dir faiss-cpu==${VERSION}

RUN python3 -c "import faiss; print(faiss.__version__)"

WORKDIR /workspace
CMD ["python3"]
