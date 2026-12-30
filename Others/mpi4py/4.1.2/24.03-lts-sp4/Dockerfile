ARG BASE=openeuler/openeuler:24.03-lts-sp4

FROM ${BASE} AS builder

ARG VERSION=4.1.2
ARG SOURCE_SHA256=56860286dc45f20e8821e93cb06669e30462348bf866f685553fa4b712d58d02
ARG CYTHON_VERSION=3.0.1
ARG BUILD_VERSION=1.2.2
ARG WHEEL_VERSION=0.45.1

RUN dnf install -y \
      gcc gcc-c++ make \
      python3-devel python3-pip \
      openmpi-devel \
      curl ca-certificates \
    && dnf clean all

RUN pip install --no-cache-dir --timeout 60 --retries 3 \
      -i https://pypi.tuna.tsinghua.edu.cn/simple \
      --extra-index-url https://pypi.org/simple \
      cython==${CYTHON_VERSION} build==${BUILD_VERSION} wheel==${WHEEL_VERSION}

RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o /tmp/mpi4py-${VERSION}.tar.gz \
      https://github.com/mpi4py/mpi4py/releases/download/${VERSION}/mpi4py-${VERSION}.tar.gz && \
    echo "${SOURCE_SHA256}  /tmp/mpi4py-${VERSION}.tar.gz" | sha256sum -c - && \
    mkdir -p /opt/mpi4py && \
    tar -xzf /tmp/mpi4py-${VERSION}.tar.gz -C /opt/mpi4py --strip-components=1 && \
    rm -f /tmp/mpi4py-${VERSION}.tar.gz && \
    pip install --no-cache-dir --no-build-isolation --timeout 60 --retries 3 \
      --prefix=/usr --root=/opt/mpi4py-root \
      /opt/mpi4py

FROM ${BASE}

ARG VERSION=4.1.2

RUN dnf install -y \
      openmpi \
      python3 \
    && dnf clean all

COPY --from=builder /opt/mpi4py-root/ /
COPY --from=builder /opt/mpi4py/LICENSE.rst /usr/local/share/licenses/mpi4py/LICENSE.rst

RUN python3 -c "import mpi4py; assert mpi4py.__version__ == '${VERSION}', mpi4py.__version__"

WORKDIR /workspace

USER root

CMD ["python3"]
