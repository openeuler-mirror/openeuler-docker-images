ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=1.4.4

RUN dnf install -y \
      curl ca-certificates tar gzip \
    && dnf clean all

RUN curl -fSL --connect-timeout 30 --max-time 300 --retry 3 --retry-delay 5 \
      -o /tmp/figtree.tgz \
      https://github.com/rambaut/figtree/releases/download/v${VERSION}/FigTree_v${VERSION}.tgz \
    && echo "529b867657b29e369cf81cd361e6a76bd713d488a63b91932df2385800423aa8  /tmp/figtree.tgz" | sha256sum -c - \
    && mkdir -p /opt/figtree \
    && tar -xzf /tmp/figtree.tgz -C /opt/figtree --strip-components=1 \
    && rm -f /tmp/figtree.tgz \
    && sed -i 's|lib/figtree.jar|/opt/figtree/lib/figtree.jar|' /opt/figtree/bin/figtree \
    && chmod +x /opt/figtree/bin/figtree

FROM ${BASE}

RUN dnf install -y \
      java-17-openjdk-headless \
    && dnf clean all

COPY --from=builder /opt/figtree /opt/figtree
RUN ln -s /opt/figtree/bin/figtree /usr/local/bin/figtree

ENV FIGTREE_HOME=/opt/figtree \
    PATH=/opt/figtree/bin:${PATH}

WORKDIR /workspace

USER root

CMD ["/bin/bash"]
