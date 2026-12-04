ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=6.1.0

RUN yum install -y git python3-pip python3-pandas python3-numpy python3-requests python3-matplotlib && \
    yum clean all && \
    python3 -m pip install biopython

RUN git clone -b ${VERSION} https://gitlab.com/ezlab/busco.git && \
    cd busco/ && \
    python3 -m pip install .
