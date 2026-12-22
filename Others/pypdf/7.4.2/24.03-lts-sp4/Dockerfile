ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=7.4.2

RUN dnf install -y \
      python3-pip && \
    dnf clean all

RUN python3 -m venv /opt/pypdf && \
    /opt/pypdf/bin/pip install --no-cache-dir --timeout 60 --retries 3 \
      --index-url https://pypi.tuna.tsinghua.edu.cn/simple \
      --extra-index-url https://pypi.org/simple \
      pypdf==${VERSION}

FROM ${BASE}

ARG VERSION=7.4.2

COPY --from=builder /opt/pypdf /opt/pypdf

ENV PATH=/opt/pypdf/bin:$PATH
ENV VERSION=${VERSION}

RUN python3 -c "import pypdf; assert pypdf.__version__ == '${VERSION}', pypdf.__version__"

WORKDIR /workspace
USER root

CMD ["python3", "-c", "import pypdf; print(pypdf.__version__)"]
