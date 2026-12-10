ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=3.15
ARG COMMIT=e9da9c648e494186bf76bb206bbacf02c05a8183

RUN dnf install -y \
      gcc gcc-c++ make cmake \
      wget && \
    dnf clean all

WORKDIR /opt

RUN wget -q -T 30 --tries 3 https://github.com/uxlfoundation/oneDNN/archive/${COMMIT}.tar.gz \
    && tar -zxf ${COMMIT}.tar.gz \
    && mv oneDNN-${COMMIT} oneDNN \
    && rm -f ${COMMIT}.tar.gz

WORKDIR /opt/oneDNN/build

RUN cmake -DCMAKE_INSTALL_PREFIX=/usr/local \
          -DCMAKE_INSTALL_LIBDIR=lib \
          -DONEDNN_BUILD_EXAMPLES=OFF \
          -DONEDNN_BUILD_TESTS=OFF \
          .. \
    && cmake --build . --parallel $(nproc) \
    && cmake --install .

RUN g++ -std=c++11 -O2 -fopenmp \
        -I/usr/local/include \
        -I/opt/oneDNN/examples \
        /opt/oneDNN/examples/getting_started.cpp \
        -L/usr/local/lib \
        -Wl,-rpath,/usr/local/lib \
        -ldnnl \
        -o /usr/local/bin/onednn-getting-started

FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

COPY --from=builder /usr/local/lib /usr/local/lib
COPY --from=builder /usr/local/include /usr/local/include
COPY --from=builder /usr/local/bin/onednn-getting-started /usr/local/bin/onednn-getting-started
COPY --from=builder /usr/local/share/doc/dnnl /usr/local/share/doc/dnnl

RUN echo /usr/local/lib > /etc/ld.so.conf.d/onednn.conf && ldconfig

USER root

CMD ["onednn-getting-started"]
