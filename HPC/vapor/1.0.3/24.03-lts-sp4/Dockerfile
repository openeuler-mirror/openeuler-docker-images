ARG BASE=openeuler/openeuler:24.03-lts-sp4

FROM ${BASE} AS builder

ARG VERSION=1.0.3
ARG COMMIT=8796f20d347a5ab4aef86ee6da51bf6ad26d326b

RUN dnf install -y \
      python3-pip python3-setuptools python3-wheel \
      curl ca-certificates tar gzip && \
    dnf clean all

RUN curl -fSL --connect-timeout 30 --retry 3 \
      -o /tmp/vapor.tar.gz \
      https://github.com/connor-lab/vapor/archive/${COMMIT}.tar.gz && \
    mkdir -p /tmp/vapor-src && \
    tar -xzf /tmp/vapor.tar.gz -C /tmp/vapor-src --strip-components=1 && \
    rm -f /tmp/vapor.tar.gz

RUN python3 -m venv --system-site-packages /opt/venv && \
    /opt/venv/bin/pip install --no-cache-dir --no-deps --no-build-isolation \
      --timeout 60 --retries 3 /tmp/vapor-src

FROM ${BASE}

ARG VERSION=1.0.3

RUN dnf install -y \
      python3 \
      python3-numpy \
      python3-setuptools && \
    dnf clean all

COPY --from=builder /opt/venv /opt/venv
COPY --from=builder /tmp/vapor-src/COPYING /usr/share/licenses/vapor/COPYING

ENV PATH=/opt/venv/bin:${PATH}

WORKDIR /data

USER root

CMD ["/bin/bash"]
