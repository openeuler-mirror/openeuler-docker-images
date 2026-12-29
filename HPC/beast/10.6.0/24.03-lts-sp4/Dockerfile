ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=10.6.0

RUN dnf install -y \
      curl tar gzip && \
    dnf clean all

RUN curl -fSL --connect-timeout 30 --retry 3 -o /tmp/BEAST_X_v${VERSION}.tgz \
      https://github.com/beast-dev/beast-mcmc/releases/download/v${VERSION}/BEAST_X_v${VERSION}.tgz && \
    echo "9c5f255d7e6184af4b2a066eae3df07dd24e1dc35cb7cd13c8e4b73778526f33  /tmp/BEAST_X_v${VERSION}.tgz" | sha256sum -c - && \
    mkdir -p /opt/beast && \
    tar -xzf /tmp/BEAST_X_v${VERSION}.tgz --strip-components=1 -C /opt/beast && \
    rm -f /tmp/BEAST_X_v${VERSION}.tgz

FROM ${BASE}

ARG VERSION=10.6.0

RUN dnf install -y \
      java-11-openjdk-headless && \
    dnf clean all

COPY --from=builder /opt/beast /opt/beast

ENV PATH=/opt/beast/bin:$PATH

WORKDIR /data

USER root
CMD ["/bin/bash"]
