ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=7.4.1
ARG FLIT_CORE_VERSION=3.11.0

RUN dnf install -y \
      --disablerepo="*" --enablerepo=OS \
      --setopt=skip_if_unavailable=True \
      python3-pip \
      curl tar && \
    dnf clean all

RUN python3 -m venv --system-site-packages /opt/pypdf && \
    /opt/pypdf/bin/pip install --no-cache-dir --timeout 60 --retries 3 \
      -i https://pypi.org/simple \
      flit-core==${FLIT_CORE_VERSION}

RUN curl -fSL --connect-timeout 30 --max-time 300 --retry 3 --retry-delay 5 \
      -o /tmp/pypdf-${VERSION}.tar.gz \
      https://github.com/py-pdf/pypdf/archive/refs/tags/${VERSION}.tar.gz && \
    /opt/pypdf/bin/pip install --no-cache-dir --no-build-isolation --no-deps \
      /tmp/pypdf-${VERSION}.tar.gz && \
    rm -f /tmp/pypdf-${VERSION}.tar.gz

FROM ${BASE}

ARG VERSION=7.4.1

COPY --from=builder /opt/pypdf /opt/pypdf

ENV PATH=/opt/pypdf/bin:$PATH
ENV VERSION=${VERSION}

RUN python3 -c "import pypdf; assert pypdf.__version__ == '${VERSION}', pypdf.__version__"

WORKDIR /workspace
USER root

CMD ["python3"]
