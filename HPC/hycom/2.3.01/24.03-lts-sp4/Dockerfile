ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM $BASE
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=2.3.01
ARG COMMIT=e9301789916cc2ba25b21b370d949407eab9b19d

ENV PATH=/usr/lib64/openmpi/bin:$PATH \
    LD_LIBRARY_PATH=/usr/lib64/openmpi/lib

RUN yum install -y \
        gcc gcc-c++ gcc-gfortran make git openmpi-devel && \
    yum clean all && rm -rf /var/cache/yum

RUN git clone --recursive https://github.com/HYCOM/HYCOM-src.git /src && \
    cd /src && git checkout ${COMMIT}

COPY config/generic-gnu-relo_mpi /src/config/generic-gnu-relo_mpi

RUN cd /src && make hycom ARCH=generic-gnu-relo TYPE=mpi

RUN cp /src/hycom /usr/local/bin/hycom && \
    rm -rf /src

RUN ldd /usr/local/bin/hycom | grep -q "not found" && \
    echo "hycom has unresolved shared library dependencies" && exit 1 || \
    echo "hycom shared library dependencies OK"

RUN timeout 8 hycom < /dev/null

WORKDIR /workspace
CMD ["/bin/bash"]
