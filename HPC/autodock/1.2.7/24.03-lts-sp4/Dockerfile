ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM $BASE
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)
ARG VERSION=v1.2.7
RUN yum install -y \
        git gcc gcc-c++ make which \
        boost-devel swig python3 python3-devel python3-numpy \
        python3-setuptools python3-wheel python3-packaging && \
    yum clean all && rm -rf /var/cache/yum
RUN git clone -b ${VERSION} https://github.com/ccsb-scripps/AutoDock-Vina.git /autodock-vina
WORKDIR /autodock-vina/build/linux/release
RUN make -j $(nproc) C_PLATFORM=-pthread && \
    cp vina /usr/bin/ && \
    cp vina_split /usr/bin/
WORKDIR /autodock-vina/build/python
RUN python3 setup.py build install
WORKDIR /workspace
CMD ["/bin/bash"]
