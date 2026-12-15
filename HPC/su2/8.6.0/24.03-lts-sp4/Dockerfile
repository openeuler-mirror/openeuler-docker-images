ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM $BASE AS builder
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)
ARG VERSION=8.6.0
RUN dnf install -y \
      gcc gcc-c++ git make \
      openmpi-devel \
      python3 && \
    dnf clean all
RUN for i in 1 2 3 4 5; do \
      git clone --branch v${VERSION} --depth=1 https://github.com/su2code/SU2.git /usr/src/su2 && break; \
      if [ "$i" -eq 5 ]; then exit 1; fi; \
      sleep 5; \
    done
WORKDIR /usr/src/su2
RUN ./meson.py setup build --prefix=/usr/local/su2 -Dcpu-arch= && \
    ./ninja -C build install

FROM $BASE
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)
RUN dnf install -y \
      openmpi \
      python3-numpy python3-scipy && \
    dnf clean all
ENV PATH=/usr/local/su2/bin:$PATH
ENV SU2_RUN=/usr/local/su2/bin
ENV SU2_HOME=/usr/local/su2
ENV PYTHONPATH=/usr/local/su2/bin
COPY --from=builder /usr/local/su2 /usr/local/su2
USER root
WORKDIR /workspace
CMD ["/bin/bash"]
