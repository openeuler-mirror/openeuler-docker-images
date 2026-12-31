ARG BASE=openeuler/openeuler:24.03-lts-sp4

FROM ${BASE} AS builder

ARG VERSION=7.2.2
ARG PSUTIL_SHA256=38f406bf21acc67e45f414b7980463b2e6e6270ba3616ffd41995d997078cbe6

RUN dnf install -y \
      gcc python3-devel \
      python3-pip python3-setuptools python3-wheel \
    && dnf clean all

RUN curl -fSL --connect-timeout 30 --max-time 300 --retry 3 --retry-delay 5 \
      -o /tmp/psutil-${VERSION}.tar.gz \
      https://github.com/giampaolo/psutil/archive/refs/tags/release-${VERSION}.tar.gz && \
    echo "${PSUTIL_SHA256}  /tmp/psutil-${VERSION}.tar.gz" | sha256sum -c - && \
    python3 -m pip install --no-cache-dir --no-deps --no-build-isolation \
      --target=/opt/psutil /tmp/psutil-${VERSION}.tar.gz && \
    rm -f /tmp/psutil-${VERSION}.tar.gz

FROM ${BASE}

ARG VERSION=7.2.2

COPY --from=builder /opt/psutil /opt/psutil

ENV PYTHONPATH=/opt/psutil
ENV VERSION=${VERSION}

RUN python3 -c "import psutil; assert psutil.__version__ == '${VERSION}', psutil.__version__"

WORKDIR /workspace

USER root

CMD ["python3"]
