ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=2.8.1

RUN dnf install -y \
      gcc gcc-c++ \
      python3-devel python3-pip \
      curl tar gzip && \
    dnf clean all

RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o /tmp/Sniffles-${VERSION}.tar.gz \
      https://github.com/fritzsedlazeck/Sniffles/archive/refs/tags/v${VERSION}.tar.gz && \
    printf '%s  %s\n' '7e910caf8ce9226e5c2929a437e2a31ae16823cf0ec01bc2f79c4cd2b15c5dee' /tmp/Sniffles-${VERSION}.tar.gz | sha256sum -c - && \
    mkdir -p /tmp/Sniffles-${VERSION} && \
    tar -xzf /tmp/Sniffles-${VERSION}.tar.gz -C /tmp/Sniffles-${VERSION} --strip-components=1 && \
    rm -f /tmp/Sniffles-${VERSION}.tar.gz

RUN python3 -m venv /opt/venv && \
    /opt/venv/bin/pip install --no-cache-dir --timeout 60 --retries 3 \
      -i https://pypi.tuna.tsinghua.edu.cn/simple \
      --extra-index-url https://pypi.org/simple \
      setuptools==68.0.0 wheel==0.45.1 && \
    /opt/venv/bin/pip install --no-cache-dir --timeout 60 --retries 3 --no-build-isolation \
      -i https://pypi.tuna.tsinghua.edu.cn/simple \
      --extra-index-url https://pypi.org/simple \
      pysam==0.22.1 edlib==1.3.9.post1 psutil==6.1.1 numpy==2.2.6 pyspoa==0.2.1 && \
    /opt/venv/bin/pip install --no-cache-dir --timeout 60 --retries 3 --no-build-isolation --no-deps \
      -i https://pypi.tuna.tsinghua.edu.cn/simple \
      --extra-index-url https://pypi.org/simple \
      /tmp/Sniffles-${VERSION}

FROM ${BASE}

COPY --from=builder /opt/venv /opt/venv

ENV PATH=/opt/venv/bin:${PATH}

WORKDIR /data

USER root

CMD ["/bin/bash"]
