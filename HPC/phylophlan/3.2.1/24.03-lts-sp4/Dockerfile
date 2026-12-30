ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=3.2.1

RUN dnf install -y git && \
    dnf clean all && \
    rm -rf /var/cache/dnf

RUN python3 -m venv /opt/phylophlan && \
    /opt/phylophlan/bin/pip install --no-cache-dir --timeout 60 --retries 3 \
        -i https://pypi.org/simple \
        numpy==1.26.4 \
        scipy==1.13.1 \
        pandas==2.2.3 \
        matplotlib==3.9.2 \
        seaborn==0.13.2 \
        biopython==1.84 \
        dendropy==4.6.1 \
        tqdm==4.66.5 \
        requests==2.32.3

RUN for i in 1 2 3; do \
        timeout 300 git clone --depth 1 --branch ${VERSION} https://github.com/biobakery/phylophlan.git /tmp/phylophlan && break; \
        rm -rf /tmp/phylophlan; \
        test "$i" = "3" && exit 1; \
        sleep 5; \
    done && \
    cd /tmp/phylophlan && \
    /opt/phylophlan/bin/pip install --no-cache-dir --timeout 60 --retries 3 --no-deps . && \
    rm -rf /tmp/phylophlan

FROM ${BASE}

COPY --from=builder /opt/phylophlan /opt/phylophlan

ENV PATH=/opt/phylophlan/bin:${PATH}

RUN phylophlan --version

WORKDIR /workspace

USER root

CMD ["/bin/bash"]
