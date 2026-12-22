ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=1.1.0

RUN dnf install -y \
      python3 python3-pip python3-devel \
      gcc gcc-c++ make \
      curl tar gzip \
      && dnf clean all

RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o /tmp/swe-agent.tar.gz \
      https://github.com/SWE-agent/SWE-agent/archive/refs/tags/v${VERSION}.tar.gz && \
    mkdir -p /app && \
    tar -xzf /tmp/swe-agent.tar.gz -C /app --strip-components=1 && \
    rm -f /tmp/swe-agent.tar.gz

RUN python3 -m venv /opt/venv && \
    /opt/venv/bin/pip install --no-cache-dir --timeout 60 --retries 3 \
      -i https://repo.huaweicloud.com/repository/pypi/simple \
      setuptools wheel && \
    /opt/venv/bin/pip install --no-cache-dir --no-build-isolation --timeout 60 --retries 3 \
      -i https://repo.huaweicloud.com/repository/pypi/simple \
      -e /app

FROM ${BASE}

ARG VERSION=1.1.0

RUN dnf install -y git && \
    dnf clean all

COPY --from=builder /opt/venv /opt/venv
COPY --from=builder /app /app

ENV PATH="/opt/venv/bin:${PATH}"

WORKDIR /app

ENTRYPOINT ["sweagent"]
CMD ["--help"]
