ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=3.2.1

ENV LANG=C.UTF-8 \
    DEEPMD_HOME=/opt/deepmd-kit

RUN dnf -y install --nodocs --setopt=install_weak_deps=False \
        python3 python3-pip && \
    dnf clean all && rm -rf /var/cache/dnf

RUN pip3 install --upgrade pip && \
    pip3 install --index-url https://download.pytorch.org/whl/cpu --extra-index-url https://pypi.org/simple torch==2.11.0+cpu mpich && \
    pip3 install numpy && \
    pip3 install deepmd-kit==${VERSION}

WORKDIR ${DEEPMD_HOME}

LABEL org.opencontainers.image.title="deepmd-kit" \
    org.opencontainers.image.version="${VERSION}"
