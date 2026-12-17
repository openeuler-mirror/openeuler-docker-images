ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=20260817.0

RUN dnf install -y \
      gcc gcc-c++ make cmake \
      curl \
    && dnf clean all \
    && rm -rf /var/cache/dnf

WORKDIR /opt

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o abseil-cpp-${VERSION}.tar.gz \
      https://github.com/abseil/abseil-cpp/releases/download/${VERSION}/abseil-cpp-${VERSION}.tar.gz \
    && echo "f7e05179df39c45434cad433f5783840bb3788ef322976f9138bc6b72b3a107d  abseil-cpp-${VERSION}.tar.gz" | sha256sum -c - \
    && tar -xzf abseil-cpp-${VERSION}.tar.gz \
    && mv abseil-cpp-${VERSION} /opt/abseil \
    && rm abseil-cpp-${VERSION}.tar.gz

RUN cmake -S /opt/abseil -B /opt/abseil/build \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_INSTALL_PREFIX=/usr/local \
      -DCMAKE_CXX_STANDARD=17 \
      -DBUILD_SHARED_LIBS=ON \
      -DABSL_ENABLE_INSTALL=ON \
      -DABSL_PROPAGATE_CXX_STD=ON \
      -DABSL_BUILD_TESTING=OFF \
      -DBUILD_TESTING=OFF \
    && cmake --build /opt/abseil/build -j$(nproc) \
    && cmake --install /opt/abseil/build \
    && mkdir -p /usr/local/share/licenses/abseil-cpp \
    && cp /opt/abseil/LICENSE /usr/local/share/licenses/abseil-cpp/LICENSE

FROM ${BASE}

ARG VERSION=20260817.0

RUN dnf install -y \
      gcc gcc-c++ make cmake \
    && dnf clean all \
    && rm -rf /var/cache/dnf

COPY --from=builder /usr/local/ /usr/local/

RUN printf '/usr/local/lib64\n/usr/local/lib\n' > /etc/ld.so.conf.d/abseil-cpp.conf \
    && ldconfig \
    && mkdir -p /usr/local/share/abseil-cpp \
    && printf '%s\n' "${VERSION}" > /usr/local/share/abseil-cpp/VERSION

USER root

CMD ["bash"]
