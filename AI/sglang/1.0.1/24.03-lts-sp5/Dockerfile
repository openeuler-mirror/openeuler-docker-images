ARG BASE=openeuler/openeuler:24.03-lts-sp5

FROM ${BASE} AS build
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG TARGETARCH
ARG VERSION=1.0.1
ARG SGL_REPO="https://github.com/sgl-project/sglang"

ENV LANG=C.UTF-8 \
    SGL_HOME=/opt/sglang \
    PATH=/root/.cargo/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin

RUN dnf -y install --nodocs --setopt=install_weak_deps=False \
        git wget curl tar gzip make cmake \
        gcc gcc-c++ \
        python3 python3-pip python3-devel \
        openssl openssl-devel \
        zlib zlib-devel bzip2 xz \
        numactl numactl-devel \
        rust cargo \
    && dnf clean all && rm -rf /var/cache/dnf

WORKDIR /opt

RUN git clone --depth 1 --branch v${VERSION} ${SGL_REPO} ${SGL_HOME}

WORKDIR ${SGL_HOME}

RUN pip3 install --no-cache-dir --break-system-packages \
        --upgrade pip setuptools wheel && \
    pip3 install --no-cache-dir --break-system-packages \
        --extra-index-url https://download.pytorch.org/whl/cu134 \
        --target ${SGL_HOME}/pylib sglang==${VERSION}

RUN mkdir -p ${SGL_HOME}/dist/lib && \
    find ${SGL_HOME} -type f \( -name "*.so" -o -name "*.a" \) \
        -exec cp -u {} ${SGL_HOME}/dist/lib/ \; 2>/dev/null || true

FROM ${BASE} AS runtime
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=1.0.1

ENV LANG=C.UTF-8 \
    SGL_HOME=/opt/sglang \
    PYTHONPATH=/opt/sglang/pylib \
    PATH=/opt/sglang/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin

RUN dnf -y install --nodocs --setopt=install_weak_deps=False \
        python3 python3-pip \
        numactl \
        openssl zlib \
        git curl \
    && dnf clean all && rm -rf /var/cache/dnf

COPY --from=build ${SGL_HOME} ${SGL_HOME}

WORKDIR ${SGL_HOME}

LABEL org.opencontainers.image.title="sglang" \
      org.opencontainers.image.version="${VERSION}" \
      org.opencontainers.image.description="SGLang LLM Inference Server on openEuler"

CMD ["python3", "-m", "sglang.launch_server", "--help"]
