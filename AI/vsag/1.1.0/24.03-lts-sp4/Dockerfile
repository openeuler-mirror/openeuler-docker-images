ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=1.1.0

RUN dnf install -y \
      gcc gcc-c++ gcc-gfortran libstdc++-static make cmake ninja-build \
      tar gzip curl ca-certificates \
      openblas-devel lapack-devel \
      libaio-devel libcurl-devel \
      python3-devel && \
    dnf clean all && rm -rf /var/cache/dnf

RUN curl -fL --connect-timeout 30 --retry 3 --retry-delay 2 \
      -o /tmp/vsag-${VERSION}.tar.gz \
      https://github.com/antgroup/vsag/archive/refs/tags/v${VERSION}.tar.gz && \
    mkdir -p /src && \
    tar -xzf /tmp/vsag-${VERSION}.tar.gz -C /src --strip-components=1 && \
    rm -f /tmp/vsag-${VERSION}.tar.gz

RUN cmake -S /src -B /build -G Ninja \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_INSTALL_PREFIX=/usr/local \
      -DCMAKE_INSTALL_LIBDIR=lib \
      -DVSAG_VERSION=v${VERSION} \
      -DENABLE_CXX11_ABI=ON \
      -DENABLE_LIBAIO=ON \
      -DENABLE_TESTS=OFF \
      -DENABLE_EXAMPLES=OFF \
      -DENABLE_TOOLS=OFF \
      -DENABLE_PYBINDS=ON \
      -DPython3_EXECUTABLE=/usr/bin/python3 && \
    cmake --build /build --parallel $(nproc) && \
    cmake --install /build && \
    ldconfig

RUN PY_SITE="$(python3 -c 'import site; print(site.getsitepackages()[0])')" && \
    mkdir -p "${PY_SITE}/pyvsag" && \
    cp -r /src/python/pyvsag/. "${PY_SITE}/pyvsag/" && \
    find /build -name "_pyvsag*.so" -exec cp {} "${PY_SITE}/pyvsag/" \; && \
    python3 -c "import sys; from pathlib import Path; Path(sys.argv[1]).write_text(Path(sys.argv[2]).read_text().replace('@PYVSAG_VERSION@', sys.argv[3]))" \
      "${PY_SITE}/pyvsag/_version.py" /src/python/pyvsag/_version.py.in "${VERSION}"

FROM ${BASE}
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=1.1.0

RUN dnf install -y \
      openblas lapack libgomp libaio libcurl ca-certificates \
      python3-numpy python3-packaging && \
    dnf clean all && rm -rf /var/cache/dnf

COPY --from=builder /usr/local/ /usr/local/
RUN echo "/usr/local/lib" > /etc/ld.so.conf.d/vsag.conf && ldconfig

WORKDIR /workspace
USER root
CMD ["/bin/bash"]
