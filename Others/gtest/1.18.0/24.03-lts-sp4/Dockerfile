ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=1.18.0

RUN dnf install -y \
      gcc gcc-c++ make cmake \
      curl tar \
    && dnf clean all \
    && rm -rf /var/cache/dnf

WORKDIR /opt

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o googletest-${VERSION}.tar.gz \
      https://github.com/google/googletest/releases/download/v${VERSION}/googletest-${VERSION}.tar.gz \
    && echo "6e3191c1455468b3fc35a417fb565c1c5071aee1b7e7f85e30cf48a98d37d8b5  googletest-${VERSION}.tar.gz" | sha256sum -c - \
    && tar -xzf googletest-${VERSION}.tar.gz \
    && mv googletest-${VERSION} /opt/googletest \
    && rm googletest-${VERSION}.tar.gz

RUN cmake -S /opt/googletest -B /opt/googletest/build \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_INSTALL_PREFIX=/usr/local \
      -DCMAKE_CXX_STANDARD=17 \
      -DBUILD_SHARED_LIBS=OFF \
      -DBUILD_GMOCK=ON \
      -DINSTALL_GTEST=ON \
    && cmake --build /opt/googletest/build -j$(nproc) \
    && cmake --install /opt/googletest/build \
    && mkdir -p /usr/local/share/licenses/gtest \
    && cp /opt/googletest/LICENSE /usr/local/share/licenses/gtest/LICENSE

FROM ${BASE}

ARG VERSION=1.18.0

RUN dnf install -y \
      gcc gcc-c++ make cmake \
      pkgconf \
    && dnf clean all \
    && rm -rf /var/cache/dnf

COPY --from=builder /usr/local/ /usr/local/

RUN mkdir -p /usr/local/share/gtest \
    && printf '%s\n' "${VERSION}" > /usr/local/share/gtest/VERSION

ENV PKG_CONFIG_PATH=/usr/local/lib64/pkgconfig:/usr/local/lib/pkgconfig
ENV VERSION=${VERSION}

USER root

CMD ["bash"]
