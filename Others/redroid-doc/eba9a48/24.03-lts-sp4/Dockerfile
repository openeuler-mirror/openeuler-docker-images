ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=eba9a48

RUN dnf install -y \
      curl tar gzip \
    && dnf clean all \
    && rm -rf /var/cache/dnf

WORKDIR /src

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o redroid-doc.tar.gz \
      https://github.com/remote-android/redroid-doc/archive/${VERSION}.tar.gz \
    && tar -xzf redroid-doc.tar.gz --strip-components=1 \
    && rm -f redroid-doc.tar.gz

FROM ${BASE}

ARG VERSION=eba9a48

ENV REDROID_DOC_VERSION=${VERSION} \
    REDROID_DOC_DIR=/usr/share/doc/redroid-doc

COPY --from=builder /src/ /usr/share/doc/redroid-doc/

RUN chmod +x /usr/share/doc/redroid-doc/debug.sh \
    && mkdir -p /usr/local/bin \
    && ln -s /usr/share/doc/redroid-doc/debug.sh /usr/local/bin/redroid-debug

WORKDIR /usr/share/doc/redroid-doc

USER root

CMD ["bash"]
