ARG BASE=openeuler/openeuler:22.03-lts-sp4
FROM openeuler/python:3.11.13-oe2203lts AS python311
FROM $BASE
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)
ARG VERSION=v1.37.0
COPY --from=python311 /usr/local/python3.11.13 /usr/local/python3.11.13
ENV PATH=/usr/local/python3.11.13/bin:$PATH
RUN pip3 install --no-cache-dir "pymeep==${VERSION#v}"
ENV LD_LIBRARY_PATH=/usr/local/lib
WORKDIR /workspace
CMD ["/bin/bash"]
