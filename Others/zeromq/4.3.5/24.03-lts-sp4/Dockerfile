ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=4.3.5

RUN dnf install -y \
      gcc gcc-c++ make cmake \
      curl \
    && dnf clean all \
    && rm -rf /var/cache/dnf

WORKDIR /opt

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o zeromq-${VERSION}.tar.gz \
      https://github.com/zeromq/libzmq/releases/download/v${VERSION}/zeromq-${VERSION}.tar.gz \
    && echo "6653ef5910f17954861fe72332e68b03ca6e4d9c7160eb3a8de5a5a913bfab43  zeromq-${VERSION}.tar.gz" | sha256sum -c - \
    && tar -xzf zeromq-${VERSION}.tar.gz \
    && mv zeromq-${VERSION} /opt/zeromq \
    && rm zeromq-${VERSION}.tar.gz

RUN cmake -S /opt/zeromq -B /opt/zeromq/build \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_INSTALL_PREFIX=/usr/local \
      -DBUILD_TESTS=OFF \
      -DWITH_DOC=OFF \
      -DWITH_DOCS=OFF \
      -DENABLE_DRAFTS=OFF \
    && cmake --build /opt/zeromq/build -j$(nproc) \
    && cmake --install /opt/zeromq/build \
    && mkdir -p /usr/local/share/licenses/zeromq \
    && cp /opt/zeromq/LICENSE /usr/local/share/licenses/zeromq/LICENSE

FROM ${BASE}

ARG VERSION=4.3.5

RUN dnf install -y \
      gcc gcc-c++ make cmake \
    && dnf clean all \
    && rm -rf /var/cache/dnf

COPY --from=builder /usr/local/ /usr/local/

RUN printf '/usr/local/lib64\n/usr/local/lib\n' > /etc/ld.so.conf.d/zeromq.conf \
    && ldconfig \
    && mkdir -p /usr/local/share/zeromq \
    && printf '%s\n' "${VERSION}" > /usr/local/share/zeromq/VERSION

USER root

CMD ["bash"]
