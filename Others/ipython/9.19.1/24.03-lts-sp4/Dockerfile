ARG BASE=openeuler/openeuler:24.03-lts-sp4

FROM ${BASE} AS builder

ARG VERSION=9.19.1
ARG IPYTHON_SHA256=06158707d8bb83f0bb0f03cc358de185dcf2fe99187bbce03e9971c22616a7c5

RUN dnf install -y \
      python3-pip python3-devel \
      gcc \
    && dnf clean all

RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o /tmp/ipython-${VERSION}-py3-none-any.whl \
      https://files.pythonhosted.org/packages/06/1f/e56e6060d8607af0ef806d026914dd8e9ba77c8abd633eef94ce6d9eb529/ipython-${VERSION}-py3-none-any.whl && \
    echo "${IPYTHON_SHA256}  /tmp/ipython-${VERSION}-py3-none-any.whl" | sha256sum -c - && \
    pip install --no-cache-dir -i https://pypi.org/simple \
      --root=/opt/ipython-root --prefix=/usr \
      /tmp/ipython-${VERSION}-py3-none-any.whl && \
    rm -f /tmp/ipython-${VERSION}-py3-none-any.whl

FROM ${BASE}

ARG VERSION=9.19.1

COPY --from=builder /opt/ipython-root/ /

RUN ipython --version | grep -qx "${VERSION}"

WORKDIR /workspace

USER root

CMD ["ipython"]
