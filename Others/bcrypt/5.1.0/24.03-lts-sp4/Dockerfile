ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=5.1.0

ENV CARGO_NET_RETRY=3 \
    CARGO_HTTP_TIMEOUT=60

RUN dnf install -y \
      gcc gcc-c++ make \
      rust cargo \
      python3-devel python3-pip \
      ca-certificates && \
    dnf clean all

RUN pip install --no-cache-dir --timeout 60 --retries 3 \
      -i https://pypi.org/simple \
      setuptools==75.8.0 \
      setuptools-rust==1.10.2

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o /tmp/bcrypt.tar.gz \
      https://github.com/pyca/bcrypt/archive/refs/tags/${VERSION}.tar.gz && \
    mkdir -p /src && \
    tar -xzf /tmp/bcrypt.tar.gz -C /src --strip-components=1 && \
    rm -f /tmp/bcrypt.tar.gz && \
    pip wheel --no-build-isolation --no-deps --timeout 60 --retries 3 -w /wheels /src

FROM ${BASE}

ARG VERSION=5.1.0

RUN dnf install -y python3-pip && \
    dnf clean all

COPY --from=builder /wheels /wheels

RUN pip install --no-cache-dir --no-index --find-links=/wheels bcrypt==${VERSION} && \
    rm -rf /wheels && \
    python3 -c "import bcrypt; assert bcrypt.__version__ == '${VERSION}'"

USER root

CMD ["python3"]
