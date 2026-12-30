ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=5.2.1
ARG GKLIB_VERSION=0.0.1

RUN dnf install -y \
      gcc gcc-c++ make cmake \
      curl tar && \
    dnf clean all

RUN curl -fSL --connect-timeout 30 --retry 3 \
      -o /tmp/gklib.tar.gz \
      https://github.com/KarypisLab/GKlib/archive/refs/tags/v${GKLIB_VERSION}.tar.gz && \
    curl -fSL --connect-timeout 30 --retry 3 \
      -o /tmp/metis.tar.gz \
      https://github.com/KarypisLab/METIS/archive/refs/tags/v${VERSION}.tar.gz && \
    tar -zxf /tmp/gklib.tar.gz -C /tmp && \
    tar -zxf /tmp/metis.tar.gz -C /tmp && \
    cd /tmp/GKlib-${GKLIB_VERSION} && \
    make config prefix=/usr/local && \
    make -j$(nproc) && \
    make install && \
    cd /tmp/METIS-${VERSION} && \
    make config shared=1 cc=gcc prefix=/usr/local gklib_path=/usr/local && \
    make -j$(nproc) && \
    make install && \
    mkdir -p /usr/local/share/licenses/METIS && \
    cp LICENSE /usr/local/share/licenses/METIS/LICENSE && \
    rm -rf /tmp/GKlib-${GKLIB_VERSION} /tmp/METIS-${VERSION} /tmp/gklib.tar.gz /tmp/metis.tar.gz

FROM ${BASE}

COPY --from=builder /usr/local/bin/gpmetis /usr/local/bin/gpmetis
COPY --from=builder /usr/local/bin/ndmetis /usr/local/bin/ndmetis
COPY --from=builder /usr/local/bin/mpmetis /usr/local/bin/mpmetis
COPY --from=builder /usr/local/bin/m2gmetis /usr/local/bin/m2gmetis
COPY --from=builder /usr/local/bin/graphchk /usr/local/bin/graphchk
COPY --from=builder /usr/local/bin/cmpfillin /usr/local/bin/cmpfillin
COPY --from=builder /usr/local/lib/libmetis.so* /usr/local/lib/
COPY --from=builder /usr/local/include/metis.h /usr/local/include/metis.h
COPY --from=builder /usr/local/share/licenses/METIS/LICENSE /usr/local/share/licenses/METIS/LICENSE

RUN echo "/usr/local/lib" > /etc/ld.so.conf.d/metis.conf && \
    ldconfig

USER root

CMD ["bash"]
