ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=5.19.0
ARG ECBUILD_VERSION=3.11.0

RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

RUN dnf install -y \
      gcc gcc-c++ make cmake ninja-build \
      curl ca-certificates \
      boost-devel openssl-devel zlib-devel libxcrypt-devel \
      python3-devel pybind11-devel && \
    dnf clean all

RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o /tmp/ecbuild.tar.gz \
      https://github.com/ecmwf/ecbuild/archive/refs/tags/${ECBUILD_VERSION}.tar.gz && \
    mkdir -p /build/ecbuild && \
    tar -xzf /tmp/ecbuild.tar.gz -C /build/ecbuild --strip-components=1 && \
    rm -f /tmp/ecbuild.tar.gz && \
    cmake -S /build/ecbuild -B /build/ecbuild/build \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_INSTALL_PREFIX=/opt/ecbuild \
      -DENABLE_TESTS=OFF && \
    cmake --build /build/ecbuild/build -j$(nproc) && \
    cmake --install /build/ecbuild/build

RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o /tmp/ecflow.tar.gz \
      https://github.com/ecmwf/ecflow/releases/download/${VERSION}/ecFlow-${VERSION}-Source.tar.gz && \
    echo "84c7efe001ff293498d8313440c91f57596cd404d3391c5ed8777888b32e55e7  /tmp/ecflow.tar.gz" | sha256sum -c - && \
    mkdir -p /build/ecflow && \
    tar -xzf /tmp/ecflow.tar.gz -C /build/ecflow --strip-components=1 && \
    rm -f /tmp/ecflow.tar.gz && \
    cmake -S /build/ecflow -B /build/ecflow/build -G Ninja \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_INSTALL_PREFIX=/opt/ecflow \
      -DCMAKE_PREFIX_PATH=/opt/ecbuild \
      -DENABLE_SERVER=ON \
      -DENABLE_PYTHON=ON \
      -DENABLE_UI=OFF \
      -DENABLE_SSL=ON \
      -DENABLE_HTTP=ON \
      -DENABLE_UDP=ON \
      -DENABLE_TESTS=OFF \
      -DENABLE_ALL_TESTS=OFF \
      -DENABLE_STATIC_BOOST_LIBS=OFF \
      -DBoost_INCLUDE_DIR=/usr/include \
      -DPython3_EXECUTABLE=/usr/bin/python3 && \
    cmake --build /build/ecflow/build -j$(nproc) && \
    cmake --install /build/ecflow/build && \
    mkdir -p /opt/ecflow/share/licenses/ecflow && \
    cp /build/ecflow/LICENSE /build/ecflow/NOTICE /build/ecflow/COPYING /opt/ecflow/share/licenses/ecflow/ && \
    rm -rf /build/ecflow

FROM ${BASE}

RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

RUN dnf install -y \
      shadow-utils \
      boost-chrono boost-date-time boost-program-options boost-system \
      openssl-libs zlib python3 && \
    dnf clean all && \
    groupadd -r ecflow && \
    useradd -r -g ecflow -d /home/ecflow -m ecflow

COPY --from=builder /opt/ecflow /opt/ecflow

ENV PATH=/opt/ecflow/bin:$PATH \
    LD_LIBRARY_PATH=/opt/ecflow/lib \
    PYTHONPATH=/opt/ecflow/lib/python3.11/site-packages \
    ECF_HOME=/home/ecflow \
    ECF_PORT=3141 \
    LANG=C.utf8

USER ecflow
WORKDIR /home/ecflow

EXPOSE 3141

HEALTHCHECK --interval=30s --timeout=10s --start-period=15s --retries=3 \
    CMD ecflow_client --ping --host=localhost --port=${ECF_PORT:-3141}

CMD ["ecflow_server"]
