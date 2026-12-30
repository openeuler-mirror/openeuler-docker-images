ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=2.8
ARG SOURCE_SHA256=1578b93d7d36ec8fa47c57e51da1728133552d315f9da882510daf9ecf42e5f1

RUN dnf install -y \
      gcc make \
      zlib-devel \
      curl tar gzip && \
    dnf clean all

WORKDIR /opt/pigz

RUN curl -fSL --connect-timeout 30 --max-time 300 --retry 3 --retry-delay 5 \
      -o pigz.tar.gz \
      "https://github.com/madler/pigz/archive/fe4894f57739e3039a2ffc2a2a360d35e19bacbe.tar.gz" && \
    echo "${SOURCE_SHA256}  pigz.tar.gz" | sha256sum -c - && \
    tar -xzf pigz.tar.gz --strip-components=1 && \
    rm -f pigz.tar.gz && \
    make && \
    install -Dm755 pigz /usr/local/bin/pigz && \
    install -Dm755 unpigz /usr/local/bin/unpigz

FROM ${BASE}

ARG VERSION=2.8

RUN dnf install -y zlib && \
    dnf clean all

COPY --from=builder /usr/local/bin/pigz /usr/local/bin/pigz
COPY --from=builder /usr/local/bin/unpigz /usr/local/bin/unpigz
COPY --from=builder /opt/pigz/README /usr/local/share/licenses/pigz/README
COPY --from=builder /opt/pigz/pigz.1 /usr/local/share/man/man1/pigz.1

ENV VERSION=${VERSION}

WORKDIR /workspace
USER root

CMD ["pigz", "--version"]
