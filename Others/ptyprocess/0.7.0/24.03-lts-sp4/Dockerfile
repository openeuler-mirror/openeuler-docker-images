ARG BASE=openeuler/openeuler:24.03-lts-sp4

FROM ${BASE}

ARG VERSION=0.7.0

RUN dnf install -y python3-ptyprocess-${VERSION} && \
    dnf clean all

RUN python3 -c "import ptyprocess; assert ptyprocess.__version__ == '${VERSION}', ptyprocess.__version__"

USER root

CMD ["python3"]
