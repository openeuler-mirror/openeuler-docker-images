ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=3.2.0

RUN dnf install -y \
      gcc make cmake \
      curl \
    && dnf clean all \
    && rm -rf /var/cache/dnf

WORKDIR /opt

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o GmSSL-${VERSION}.tar.gz \
      https://github.com/guanzhi/GmSSL/archive/refs/tags/v${VERSION}.tar.gz \
    && echo "b0bb50f935c1b35c614ff0a7f235b00520b86a3e9a659a681d77be6dadcb5d6b  GmSSL-${VERSION}.tar.gz" | sha256sum -c - \
    && tar -zxf GmSSL-${VERSION}.tar.gz \
    && rm GmSSL-${VERSION}.tar.gz

RUN cmake -S /opt/GmSSL-${VERSION} -B /opt/GmSSL-${VERSION}/build \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_INSTALL_PREFIX=/usr/local \
      -DBUILD_SHARED_LIBS=ON \
    && cmake --build /opt/GmSSL-${VERSION}/build -j$(nproc) \
    && DESTDIR=/opt/gmssl cmake --install /opt/GmSSL-${VERSION}/build \
    && mkdir -p /opt/gmssl/usr/local/share/licenses/gmssl \
    && cp /opt/GmSSL-${VERSION}/LICENSE /opt/gmssl/usr/local/share/licenses/gmssl/LICENSE

FROM ${BASE}

ARG VERSION=3.2.0

COPY --from=builder /opt/gmssl/usr/local/ /usr/local/

RUN printf '/usr/local/lib\n' > /etc/ld.so.conf.d/gmssl.conf \
    && ldconfig

ENV LD_LIBRARY_PATH=/usr/local/lib
ENV VERSION=${VERSION}

USER root

CMD ["bash"]
