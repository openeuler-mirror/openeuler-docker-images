ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=3.2.2

RUN dnf install -y \
      gcc make cmake \
      curl tar \
      && if [ "$(uname -m)" = "x86_64" ]; then dnf install -y nasm; fi \
    && dnf clean all \
    && rm -rf /var/cache/dnf

WORKDIR /opt

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o libjpeg-turbo-${VERSION}.tar.gz \
      https://github.com/libjpeg-turbo/libjpeg-turbo/releases/download/${VERSION}/libjpeg-turbo-${VERSION}.tar.gz \
    && echo "6d47c2b56790451c118a7a5d6a905c7a0f0ca51ba7adeaf5321f576d95ed385a  libjpeg-turbo-${VERSION}.tar.gz" | sha256sum -c - \
    && tar -zxf libjpeg-turbo-${VERSION}.tar.gz \
    && rm -f libjpeg-turbo-${VERSION}.tar.gz

RUN cmake -S /opt/libjpeg-turbo-${VERSION} -B /opt/libjpeg-turbo-build \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_INSTALL_PREFIX=/usr/local \
      -DENABLE_SHARED=ON \
      -DENABLE_STATIC=OFF \
      -DWITH_TURBOJPEG=ON \
      -DWITH_TOOLS=ON \
      -DWITH_TESTS=OFF \
    && cmake --build /opt/libjpeg-turbo-build -j$(nproc) \
    && DESTDIR=/opt/libjpeg-turbo-root cmake --install /opt/libjpeg-turbo-build

FROM ${BASE}

ARG VERSION=3.2.2

COPY --from=builder /opt/libjpeg-turbo-root/usr/local/ /usr/local/

RUN printf '/usr/local/lib64\n/usr/local/lib\n' > /etc/ld.so.conf.d/libjpeg-turbo.conf \
    && ldconfig

WORKDIR /workspace

USER root

CMD ["bash"]
