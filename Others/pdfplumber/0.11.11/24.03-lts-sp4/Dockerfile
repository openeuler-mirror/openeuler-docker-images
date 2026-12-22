ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=0.11.11

RUN dnf install -y \
      python3-pip \
      curl \
      tar gzip \
    && dnf clean all

RUN curl -fSL --connect-timeout 30 --max-time 300 --retry 3 --retry-delay 5 \
      -o /tmp/pdfplumber-${VERSION}.tar.gz \
      https://github.com/jsvine/pdfplumber/archive/refs/tags/v${VERSION}.tar.gz \
    && echo "0cfa4095ffd03ed2cb5d7ba64cf4d8bbe3f0d48bbe4c8d9d35198cd012d10d62  /tmp/pdfplumber-${VERSION}.tar.gz" | sha256sum -c - \
    && python3 -m venv /opt/pdfplumber \
    && /opt/pdfplumber/bin/pip install --no-cache-dir --timeout 60 --retries 3 \
      -i https://pypi.tuna.tsinghua.edu.cn/simple \
      --extra-index-url https://pypi.org/simple \
      pdfminer.six==20260107 \
      Pillow==13.0.0 \
      pypdfium2==5.15.2 \
      charset-normalizer==3.5.3 \
      cryptography==51.0.1 \
    && /opt/pdfplumber/bin/pip install --no-cache-dir --no-deps --timeout 60 --retries 3 \
      -i https://pypi.tuna.tsinghua.edu.cn/simple \
      --extra-index-url https://pypi.org/simple \
      /tmp/pdfplumber-${VERSION}.tar.gz \
    && rm -f /tmp/pdfplumber-${VERSION}.tar.gz

FROM ${BASE}

ARG VERSION=0.11.11

COPY --from=builder /opt/pdfplumber /opt/pdfplumber

ENV PATH=/opt/pdfplumber/bin:$PATH
ENV VERSION=${VERSION}

WORKDIR /workspace
USER root

CMD ["pdfplumber", "--help"]
