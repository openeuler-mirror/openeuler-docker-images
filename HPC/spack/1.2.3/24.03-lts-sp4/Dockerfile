ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM $BASE
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)
ARG VERSION=1.2.3
RUN yum install -y \
        git python3 python3-pip which && \
    yum clean all && rm -rf /var/cache/yum
RUN git clone -b v${VERSION} https://github.com/spack/spack.git /spack
ENV PATH=/spack/bin:${PATH}
WORKDIR /workspace
CMD ["/bin/bash"]
