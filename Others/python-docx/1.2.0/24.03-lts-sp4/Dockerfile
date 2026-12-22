ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=1.2.0

RUN dnf install -y \
      python3 python3-pip python3-setuptools python3-wheel \
      python3-lxml python3-typing-extensions && \
    dnf clean all && rm -rf /var/cache/dnf

RUN curl -fSL --connect-timeout 30 --max-time 300 --retry 3 --retry-delay 5 \
      -o /tmp/python-docx-${VERSION}.tar.gz \
      https://github.com/python-openxml/python-docx/archive/refs/tags/v${VERSION}.tar.gz && \
    pip3 install --no-cache-dir --no-deps --no-build-isolation \
      --target=/opt/python-docx /tmp/python-docx-${VERSION}.tar.gz && \
    rm -f /tmp/python-docx-${VERSION}.tar.gz

FROM ${BASE}

ARG VERSION=1.2.0

RUN dnf install -y \
      python3 python3-lxml python3-typing-extensions && \
    dnf clean all && rm -rf /var/cache/dnf

COPY --from=builder /opt/python-docx /opt/python-docx

ENV PYTHONPATH=/opt/python-docx
ENV VERSION=${VERSION}

WORKDIR /workspace
USER root

CMD ["python3"]
