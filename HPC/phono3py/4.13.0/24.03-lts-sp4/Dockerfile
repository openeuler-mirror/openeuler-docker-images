ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM $BASE
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)
ARG VERSION=4.13.0
ARG TAG=v${VERSION}
RUN yum install -y \
        gcc gcc-c++ make cmake git \
        python3 python3-pip python3-devel \
        openblas-devel libgomp && \
    yum clean all && rm -rf /var/cache/yum
RUN pip3 install --no-cache-dir "phonopy>=4.13.0,<4.14.0" && \
    git clone -b ${TAG} --depth=1 https://github.com/phonopy/phono3py.git /phono3py && \
    cd /phono3py && \
    sed -i 's/cmake\.verbose/build.verbose/g' pyproject.toml && \
    USE_CONDA_PATH=OFF pip3 install --no-cache-dir . && \
    rm -rf /phono3py
WORKDIR /workspace
CMD ["/bin/bash"]
