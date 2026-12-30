ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=11.0.0

RUN dnf install -y \
      gcc gcc-c++ make cmake \
      curl \
    && dnf clean all \
    && rm -rf /var/cache/dnf

WORKDIR /opt

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o tinyxml2-${VERSION}.tar.gz \
      https://github.com/leethomason/tinyxml2/archive/refs/tags/${VERSION}.tar.gz \
    && tar -xzf tinyxml2-${VERSION}.tar.gz \
    && mv tinyxml2-${VERSION} /opt/tinyxml2 \
    && rm tinyxml2-${VERSION}.tar.gz

RUN cmake -S /opt/tinyxml2 -B /opt/tinyxml2/build \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_INSTALL_PREFIX=/usr/local \
      -DBUILD_SHARED_LIBS=ON \
      -Dtinyxml2_BUILD_TESTING=OFF \
    && cmake --build /opt/tinyxml2/build -j$(nproc) \
    && cmake --install /opt/tinyxml2/build \
    && mkdir -p /usr/local/share/licenses/tinyxml2 \
    && cp /opt/tinyxml2/LICENSE.txt /usr/local/share/licenses/tinyxml2/LICENSE.txt

FROM ${BASE}

ARG VERSION=11.0.0

RUN dnf install -y \
      gcc gcc-c++ make cmake \
    && dnf clean all \
    && rm -rf /var/cache/dnf

COPY --from=builder /usr/local/ /usr/local/

RUN printf '/usr/local/lib64\n/usr/local/lib\n' > /etc/ld.so.conf.d/tinyxml2.conf \
    && ldconfig \
    && mkdir -p /usr/local/share/tinyxml2 \
    && printf '%s\n' "${VERSION}" > /usr/local/share/tinyxml2/VERSION

USER root

CMD ["bash"]
