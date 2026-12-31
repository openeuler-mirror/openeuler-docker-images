ARG BASE=openeuler/openeuler:22.03-lts-sp4
FROM openeuler/python:3.11.13-oe2203lts AS python311
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=3.2.2

ENV LANG=C.UTF-8 \
    DEEPMD_HOME=/opt/deepmd-kit

COPY --from=python311 /usr/local/python3.11.13 /usr/local/python3.11.13
ENV PATH=/usr/local/python3.11.13/bin:$PATH

RUN pip3 install --upgrade pip && \
    pip3 install --index-url https://download.pytorch.org/whl/cpu --extra-index-url https://pypi.org/simple torch==2.11.0+cpu mpich && \
    pip3 install numpy && \
    pip3 install deepmd-kit==${VERSION}

WORKDIR ${DEEPMD_HOME}

LABEL org.opencontainers.image.title="deepmd-kit" \
    org.opencontainers.image.version="${VERSION}"
