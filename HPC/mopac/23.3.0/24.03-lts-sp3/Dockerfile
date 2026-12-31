ARG BASE=openeuler/openeuler:24.03-lts-sp3
FROM ${BASE} AS builder
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=23.3.0

RUN dnf install -y \
      git \
      gcc gcc-gfortran \
      cmake make \
      openblas-devel lapack-devel \
      ca-certificates && \
    dnf clean all && \
    rm -rf /var/cache/dnf

RUN git clone --depth 1 --branch v${VERSION} https://github.com/openmopac/mopac.git /build/mopac && \
    cmake -S /build/mopac -B /build/mopac/build \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_INSTALL_PREFIX=/usr/local \
      -DCMAKE_INSTALL_LIBDIR=lib \
      -DTESTS=OFF && \
    cmake --build /build/mopac/build -j"$(nproc)" && \
    cmake --install /build/mopac/build && \
    mkdir -p /usr/local/share/licenses/mopac && \
    cp /build/mopac/LICENSE /usr/local/share/licenses/mopac/LICENSE && \
    rm -rf /build/mopac

FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

RUN dnf install -y \
      libgfortran libgomp \
      openblas lapack && \
    dnf clean all && \
    rm -rf /var/cache/dnf

COPY --from=builder /usr/local/ /usr/local/

ENV LD_LIBRARY_PATH=/usr/local/lib:/usr/local/lib64
ENV PATH=/usr/local/bin:${PATH}

WORKDIR /workspace

USER root

CMD ["/bin/bash"]
