ARG BASE=openeuler/openeuler:22.03-lts-sp4
FROM $BASE
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)
ARG VERSION=4.15.0
ARG TAG=v${VERSION}
RUN yum install -y \
        gcc gcc-c++ make cmake git \
        python3 python3-pip python3-devel \
        openblas-devel libgomp \
        curl tar gzip xz ca-certificates && \
    yum clean all && rm -rf /var/cache/yum
ARG TARGETARCH
RUN set -eux; \
    arch="${TARGETARCH:-$(uname -m)}"; \
    case "${arch}" in \
        amd64|x86_64) pyarch=x86_64 ;; \
        arm64|aarch64) pyarch=aarch64 ;; \
        *) echo "Unsupported architecture: ${arch}" >&2; exit 1 ;; \
    esac; \
    curl -fsSL -o /tmp/python.tar.gz \
        "https://github.com/astral-sh/python-build-standalone/releases/download/20261215/cpython-3.11.18+20261215-${pyarch}-unknown-linux-gnu-install_only.tar.gz"; \
    mkdir -p /opt/python; \
    tar -xzf /tmp/python.tar.gz -C /opt/python --strip-components=1; \
    rm -f /tmp/python.tar.gz; \
    /opt/python/bin/python3 --version
ENV PATH="/opt/python/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"
RUN pip3 install --no-cache-dir "phonopy>=4.15.0,<4.16.0" && \
    git clone -b ${TAG} --depth=1 https://github.com/phonopy/phono3py.git /phono3py && \
    cd /phono3py && \
    sed -i 's/cmake\.verbose/build.verbose/g' pyproject.toml && \
    USE_CONDA_PATH=OFF pip3 install --no-cache-dir . && \
    rm -rf /phono3py
WORKDIR /workspace
CMD ["/bin/bash"]
