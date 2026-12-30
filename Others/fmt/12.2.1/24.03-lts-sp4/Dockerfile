ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=12.2.1

RUN dnf install -y \
      gcc gcc-c++ make cmake \
      curl \
    && dnf clean all \
    && rm -rf /var/cache/dnf

WORKDIR /opt

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o fmt-${VERSION}.tar.gz \
      https://github.com/fmtlib/fmt/archive/refs/tags/${VERSION}.tar.gz \
    && echo "449374d74f31b67796dece454d59b93e6f1538efcce0e9ac78000c98142c139e  fmt-${VERSION}.tar.gz" | sha256sum -c - \
    && tar -xzf fmt-${VERSION}.tar.gz \
    && mv fmt-${VERSION} /opt/fmt \
    && rm fmt-${VERSION}.tar.gz

RUN cmake -S /opt/fmt -B /opt/fmt/build \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_INSTALL_PREFIX=/usr/local \
      -DBUILD_SHARED_LIBS=ON \
      -DFMT_INSTALL=ON \
      -DFMT_TEST=OFF \
      -DFMT_DOC=OFF \
    && cmake --build /opt/fmt/build -j$(nproc) \
    && cmake --install /opt/fmt/build \
    && mkdir -p /usr/local/share/licenses/fmt \
    && cp /opt/fmt/LICENSE /usr/local/share/licenses/fmt/LICENSE

FROM ${BASE}

ARG VERSION=12.2.1

RUN dnf install -y \
      gcc gcc-c++ make cmake \
    && dnf clean all \
    && rm -rf /var/cache/dnf

COPY --from=builder /usr/local/ /usr/local/

RUN printf '/usr/local/lib64\n/usr/local/lib\n' > /etc/ld.so.conf.d/fmt.conf \
    && ldconfig \
    && mkdir -p /usr/local/share/fmt \
    && printf '%s\n' "${VERSION}" > /usr/local/share/fmt/VERSION

USER root

CMD ["bash"]
