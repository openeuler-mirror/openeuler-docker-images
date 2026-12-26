ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=4059a0a

RUN dnf install -y \
      curl ca-certificates tar gzip \
      gcc python3-devel zlib-devel \
      python3-pip python3-setuptools python3-wheel && \
    dnf clean all && rm -rf /var/cache/dnf

RUN curl -fSL --connect-timeout 30 --max-time 300 --retry 3 --retry-delay 5 \
      -o /tmp/nanopack-${VERSION}.tar.gz \
      https://github.com/wdecoster/nanopack/archive/${VERSION}.tar.gz && \
    mkdir -p /opt/nanopack-src && \
    tar -xzf /tmp/nanopack-${VERSION}.tar.gz -C /opt/nanopack-src --strip-components=1 && \
    rm -f /tmp/nanopack-${VERSION}.tar.gz

RUN python3 -m venv /opt/nanopack && \
    /opt/nanopack/bin/pip install --no-cache-dir --timeout 60 --retries 3 \
      -i https://pypi.tuna.tsinghua.edu.cn/simple \
      --extra-index-url https://pypi.org/simple \
      NanoPlot==1.48.0 \
      NanoStat==1.6.0 \
      NanoFilt==2.8.0 \
      NanoLyse==1.2.1 \
      nanoget==1.19.7 \
      nanomath==1.4.0 \
      NanoComp==1.25.6 \
      nanoQC==0.10.0 \
      numpy==2.4.6 \
      scipy==1.17.1 \
      pandas==2.3.3 \
      plotly==6.9.0 \
      pyarrow==27.0.0 \
      biopython==1.89 \
      pysam==0.24.1 \
      kaleido==1.5.2 \
      python-dateutil==2.9.0.post0 \
      psutil==7.2.2 \
      Python-Deprecated==1.1.0 && \
    /opt/nanopack/bin/pip install --no-cache-dir --no-deps --timeout 60 --retries 3 \
      -i https://pypi.tuna.tsinghua.edu.cn/simple \
      --extra-index-url https://pypi.org/simple \
      /opt/nanopack-src && \
    test "$(/opt/nanopack/bin/NanoPlot --version)" = "NanoPlot 1.48.0" && \
    test "$(/opt/nanopack/bin/NanoStat --version)" = "NanoStat 1.6.0" && \
    test "$(/opt/nanopack/bin/NanoFilt --version)" = "NanoFilt 2.8.0" && \
    test "$(/opt/nanopack/bin/NanoLyse --version)" = "NanoLyse 1.2.1" && \
    test "$(/opt/nanopack/bin/NanoComp --version)" = "NanoComp 1.25.6" && \
    test "$(/opt/nanopack/bin/nanoQC --version)" = "NanoQC 0.10.0" && \
    /opt/nanopack/bin/python -c "import nanopack"

FROM ${BASE}

ARG VERSION=4059a0a

RUN dnf install -y \
      libgcc libstdc++ zlib && \
    dnf clean all && rm -rf /var/cache/dnf

COPY --from=builder /opt/nanopack /opt/nanopack
COPY --from=builder /opt/nanopack-src/LICENSE /usr/local/share/licenses/nanopack/LICENSE

ENV PATH=/opt/nanopack/bin:$PATH
ENV VERSION=${VERSION}

WORKDIR /workspace
USER root

CMD ["NanoPlot", "--version"]
