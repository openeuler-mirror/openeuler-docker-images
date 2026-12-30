ARG BASE=openeuler/openeuler:24.03-lts-sp4

FROM ${BASE} AS builder

ARG VERSION=4.11.1

RUN dnf install -y \
      python3 python3-pip python3-setuptools python3-wheel \
      curl tar gzip \
    && dnf clean all

WORKDIR /opt

RUN curl -fSL --connect-timeout 30 --max-time 300 --retry 3 --retry-delay 5 \
      -o scons-${VERSION}.tar.gz \
      https://github.com/SCons/scons/archive/refs/tags/${VERSION}.tar.gz \
    && mkdir -p scons-src \
    && tar -zxf scons-${VERSION}.tar.gz -C scons-src --strip-components=1 \
    && python3 -m pip install --no-cache-dir setuptools==80.9.0 \
    && python3 -m pip wheel --no-cache-dir --no-deps --no-build-isolation --wheel-dir /wheels /opt/scons-src \
    && rm -rf scons-${VERSION}.tar.gz scons-src

FROM ${BASE}

ARG VERSION=4.11.1

RUN dnf install -y \
      python3 python3-pip \
    && dnf clean all

COPY --from=builder /wheels /wheels

RUN python3 -m pip install --no-cache-dir --no-index --find-links=/wheels scons==${VERSION} \
    && rm -rf /wheels

USER root

CMD ["scons", "--version"]
