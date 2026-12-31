ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=1.5.2

RUN dnf install -y \
      curl tar gzip \
      gcc gcc-c++ make \
      python3-devel python3-pip python3-setuptools python3-wheel \
      python3-numpy && \
    dnf clean all

RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o /tmp/obspy-${VERSION}.tar.gz \
      https://files.pythonhosted.org/packages/f2/9f/70f10c45d5685530dd99043c71cd2b201a9ec17d5a0b1f7284533fe7df9e/obspy-${VERSION}.tar.gz && \
    echo "5ac31cb8b7d807dc48ea8a10707c4465d8410980e83fa44fb7c9b9e1a70c94e7  /tmp/obspy-${VERSION}.tar.gz" | sha256sum -c - && \
    pip install --no-cache-dir --no-deps --no-build-isolation \
      --prefix=/usr/local /tmp/obspy-${VERSION}.tar.gz && \
    rm -f /tmp/obspy-${VERSION}.tar.gz

FROM ${BASE}

ARG VERSION=1.5.2

RUN dnf install -y \
      python3-numpy python3-scipy python3-matplotlib \
      python3-lxml python3-setuptools python3-sqlalchemy \
      python3-decorator python3-requests && \
    dnf clean all

COPY --from=builder /usr/local /usr/local

ENV PATH=/usr/local/bin:${PATH}
ENV VERSION=${VERSION}

WORKDIR /workspace
USER root

CMD ["python3"]
