ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=2.17.0

RUN dnf install -y \
      python3-numpy && \
    dnf clean all

RUN python3 -m venv --system-site-packages /opt/clipkit && \
    /opt/clipkit/bin/pip install --no-cache-dir --timeout 60 --retries 3 \
      -i https://pypi.org/simple \
      biopython==1.84

RUN curl -fSL --connect-timeout 30 --max-time 300 --retry 3 --retry-delay 5 \
      -o /tmp/clipkit-${VERSION}-py3-none-any.whl \
      https://github.com/JLSteenwyk/ClipKIT/releases/download/v${VERSION}/clipkit-${VERSION}-py3-none-any.whl && \
    echo "6370148d7bc94c9c2954ca84cf472a299470e7c975d1a85c46bcf837d81878db  /tmp/clipkit-${VERSION}-py3-none-any.whl" | sha256sum -c - && \
    /opt/clipkit/bin/pip install --no-cache-dir --no-deps --ignore-requires-python /tmp/clipkit-${VERSION}-py3-none-any.whl && \
    rm -f /tmp/clipkit-${VERSION}-py3-none-any.whl

FROM ${BASE}

ARG VERSION=2.17.0

RUN dnf install -y \
      python3-numpy && \
    dnf clean all

COPY --from=builder /opt/clipkit /opt/clipkit

ENV PATH=/opt/clipkit/bin:$PATH
ENV VERSION=${VERSION}

WORKDIR /workspace
USER root

CMD ["clipkit", "--help"]
