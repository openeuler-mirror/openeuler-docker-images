ARG BASE=openeuler/openeuler:24.03-lts-sp4

FROM ${BASE} AS builder

ARG VERSION=0.7.54
ARG DEEPAGENTS_SHA256=ab729c7b1e7865a49e7e590e59885bea95e480db81c30a21ceebc7bd401b684d

RUN dnf install -y \
      python3-pip \
      curl \
    && dnf clean all

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o /tmp/deepagents-${VERSION}-py3-none-any.whl \
      https://files.pythonhosted.org/packages/bb/ca/b2dc0605bf8649bc84260aa8f4ffe78e00fbfdf8c48e449ba1e0d3019291/deepagents-${VERSION}-py3-none-any.whl && \
    echo "${DEEPAGENTS_SHA256}  /tmp/deepagents-${VERSION}-py3-none-any.whl" | sha256sum -c - && \
    pip install --no-cache-dir --prefix=/usr --root=/opt/deepagents-root \
      --index-url https://pypi.org/simple \
      /tmp/deepagents-${VERSION}-py3-none-any.whl && \
    rm -f /tmp/deepagents-${VERSION}-py3-none-any.whl

FROM ${BASE}

ARG VERSION=0.7.54

COPY --from=builder /opt/deepagents-root/usr/ /usr/

RUN python3 -c "from importlib.metadata import version; from deepagents import create_deep_agent; assert version('deepagents') == '${VERSION}'; assert callable(create_deep_agent)"

WORKDIR /workspace

USER root

CMD ["sleep", "infinity"]
