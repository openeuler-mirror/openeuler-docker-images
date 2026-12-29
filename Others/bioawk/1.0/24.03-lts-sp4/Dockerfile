ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=1.0

RUN dnf install -y \
      gcc make bison \
      zlib-devel \
      curl ca-certificates tar gzip && \
    dnf clean all

WORKDIR /opt/bioawk

RUN curl -fSL --connect-timeout 30 --max-time 300 --retry 3 --retry-delay 5 \
      -o bioawk.tar.gz \
      "https://github.com/lh3/bioawk/archive/5e8b41d099a0deae7a179d5a75a5f302835a233c.tar.gz" && \
    echo "4a8baad6c699af78babd54d80f34c8c38ced70aa0898b56f81430a9a3ca57678  bioawk.tar.gz" | sha256sum -c - && \
    tar -xzf bioawk.tar.gz --strip-components=1 && \
    rm -f bioawk.tar.gz && \
    make YACC="bison -y" && \
    install -Dm755 bioawk /usr/local/bin/bioawk

FROM ${BASE}

ARG VERSION=1.0

RUN dnf install -y zlib && \
    dnf clean all

COPY --from=builder /usr/local/bin/bioawk /usr/local/bin/bioawk
COPY --from=builder /opt/bioawk/README.awk /usr/local/share/licenses/bioawk/README.awk
COPY --from=builder /opt/bioawk/README.md /usr/local/share/doc/bioawk/README.md

ENV VERSION=${VERSION}

WORKDIR /workspace
USER root

CMD ["bioawk", "--version"]
