ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM $BASE
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)
ARG VERSION=v2.3.0
ARG COMMIT=bba6dc6464fa23cb2dd936b83232d5f6284774a6
RUN yum install -y \
        git gcc gcc-c++ make cmake which \
        openmpi-devel hdf5-devel && \
    yum clean all && rm -rf /var/cache/yum
ENV PATH=/usr/lib64/openmpi/bin:${PATH}
ENV LD_LIBRARY_PATH=/usr/lib64/openmpi/lib
RUN git clone -b ${VERSION} https://gitlab.com/unigespc/palabos.git /opt/palabos && \
    cd /opt/palabos && \
    git checkout ${COMMIT} && \
    cd examples/showCases/cavity2d/build && \
    cmake .. && \
    make -j$(nproc) && \
    mkdir -p /usr/local/lib /usr/local/include /usr/local/bin && \
    cp libpalabos.a /usr/local/lib/ && \
    cp -r /opt/palabos/src/. /usr/local/include/ && \
    cp -r /opt/palabos/externalLibraries/. /usr/local/include/ && \
    cp /opt/palabos/examples/showCases/cavity2d/cavity2d /usr/local/bin/
WORKDIR /opt/palabos
CMD ["/bin/bash"]
