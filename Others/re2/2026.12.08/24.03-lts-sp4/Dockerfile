ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=2026.12.08
ARG ABSL_VERSION=20250814.1

RUN dnf install -y \
      gcc gcc-c++ make cmake \
    && dnf clean all \
    && rm -rf /var/cache/dnf

WORKDIR /opt

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o abseil.tar.gz \
      https://github.com/abseil/abseil-cpp/archive/refs/tags/${ABSL_VERSION}.tar.gz \
    && echo "1692f77d1739bacf3f94337188b78583cf09bab7e420d2dc6c5605a4f86785a1  abseil.tar.gz" | sha256sum -c - \
    && tar -zxf abseil.tar.gz \
    && mv abseil-cpp-${ABSL_VERSION} /opt/abseil \
    && rm abseil.tar.gz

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
    && cmake --install /opt/abseil/build

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o re2.tar.gz \
      "https://github.com/google/re2/archive/refs/tags/$(echo "${VERSION}" | tr '.' '-').tar.gz" \
    && echo "d1f900f69d85bf46f5c3245b447d19f1830cc0d965bc8a5554545489d5244e0e  re2.tar.gz" | sha256sum -c - \
    && tar -zxf re2.tar.gz \
    && mv re2-$(echo "${VERSION}" | tr '.' '-') /opt/re2 \
    && rm re2.tar.gz

RUN cmake -S /opt/re2 -B /opt/re2/build \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_INSTALL_PREFIX=/usr/local \
      -DCMAKE_CXX_STANDARD=17 \
      -DCMAKE_PREFIX_PATH=/usr/local \
      -DBUILD_SHARED_LIBS=ON \
      -DBUILD_TESTING=OFF \
      -DRE2_INSTALL=ON \
      -DRE2_BUILD_TESTING=OFF \
    && cmake --build /opt/re2/build -j$(nproc) \
    && cmake --install /opt/re2/build \
    && mkdir -p /usr/local/share/licenses/re2 /usr/local/share/licenses/abseil-cpp \
    && cp /opt/re2/LICENSE /usr/local/share/licenses/re2/LICENSE \
    && cp /opt/abseil/LICENSE /usr/local/share/licenses/abseil-cpp/LICENSE

FROM ${BASE}

ARG VERSION=2026.12.08

RUN dnf install -y \
      gcc gcc-c++ make pkgconf \
    && dnf clean all \
    && rm -rf /var/cache/dnf

COPY --from=builder /usr/local/ /usr/local/

RUN printf '/usr/local/lib64\n/usr/local/lib\n' > /etc/ld.so.conf.d/re2.conf \
    && ldconfig \
    && mkdir -p /usr/local/share/re2 \
    && printf '%s\n' "${VERSION}" > /usr/local/share/re2/VERSION

ENV PKG_CONFIG_PATH=/usr/local/lib64/pkgconfig:/usr/local/lib/pkgconfig
ENV VERSION=${VERSION}

USER root

CMD ["bash"]
