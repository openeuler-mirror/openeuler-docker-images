ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM $BASE
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)
ARG VERSION=v1.36.0
RUN yum install -y python3 python3-pip && \
    yum clean all && rm -rf /var/cache/yum
RUN pip3 install --no-cache-dir "pymeep==${VERSION#v}"
ENV LD_LIBRARY_PATH=/usr/local/lib
WORKDIR /workspace
CMD ["/bin/bash"]
