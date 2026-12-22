ARG BASE=openeuler/openeuler:24.03-lts-sp4

FROM ${BASE} AS build
ARG VERSION=0.8.4
ARG TARBALL_SHA256=922bd25ef695f5e518418170c9b91f14255eee9216447d63bc2bb61d92d39cd0
RUN dnf install -y \
        gcc gcc-c++ make cmake \
        curl tar && \
    dnf clean all

WORKDIR /opt

RUN curl -fSL --retry 3 --connect-timeout 10 \
        -o simde.tar.gz https://github.com/simd-everywhere/simde/archive/refs/tags/v${VERSION}.tar.gz && \
    echo "${TARBALL_SHA256}  simde.tar.gz" | sha256sum -c - && \
    tar -xzf simde.tar.gz && \
    cmake -S simde-${VERSION} -B simde-build \
        -DCMAKE_INSTALL_PREFIX=/usr/local \
        -DCMAKE_INSTALL_LIBDIR=lib \
        -DSIMDE_TEST_CMAKE_PACKAGING=OFF && \
    cmake --build simde-build --target install && \
    rm -rf simde-${VERSION} simde-build simde.tar.gz

FROM ${BASE}
RUN dnf install -y \
        gcc gcc-c++ make cmake && \
    dnf clean all

COPY --from=build /usr/local/include/simde /usr/local/include/simde
COPY --from=build /usr/local/lib/cmake/simde /usr/local/lib/cmake/simde

USER root

CMD ["bash"]
