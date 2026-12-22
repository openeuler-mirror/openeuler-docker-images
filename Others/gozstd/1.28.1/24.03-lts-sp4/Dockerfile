ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=1.28.1
ARG SOURCE_SHA256=37ef916b81ba577fcc4cc484daa479d66dd3332d1164d13edce1e356d78b4b27

RUN status=1; \
    for attempt in 1 2 3; do \
      dnf install -y \
        golang gcc glibc-devel \
        make && status=0 && break; \
      sleep 10; \
    done; \
    [ "$status" -eq 0 ] \
    && dnf clean all \
    && rm -rf /var/cache/dnf

WORKDIR /opt

RUN curl -fSL --connect-timeout 30 --max-time 600 --retry 3 --retry-delay 5 \
      -o gozstd-v${VERSION}.tar.gz \
      https://github.com/valyala/gozstd/archive/refs/tags/v${VERSION}.tar.gz \
    && echo "${SOURCE_SHA256}  gozstd-v${VERSION}.tar.gz" | sha256sum -c - \
    && tar -zxf gozstd-v${VERSION}.tar.gz \
    && rm gozstd-v${VERSION}.tar.gz

WORKDIR /opt/gozstd-${VERSION}

RUN cd zstd/lib \
    && ZSTD_LEGACY_SUPPORT=0 MOREFLAGS="-fPIC" make clean libzstd.a \
    && mv libzstd.a ../../libzstd_linux_$(go env GOARCH).a

RUN CGO_ENABLED=1 go test ./...

RUN mkdir -p /opt/gozstd-stage/usr/local/src/gozstd \
      /opt/gozstd-stage/usr/local/share/gozstd \
      /opt/gozstd-stage/usr/local/share/licenses/gozstd \
    && cp LICENSE /opt/gozstd-stage/usr/local/share/licenses/gozstd/LICENSE \
    && cp zstd/LICENSE /opt/gozstd-stage/usr/local/share/licenses/gozstd/ZSTD-LICENSE \
    && cp zstd/COPYING /opt/gozstd-stage/usr/local/share/licenses/gozstd/COPYING \
    && rm -rf zstd \
    && find . -maxdepth 1 -name 'libzstd_*.a' ! -name "libzstd_linux_$(go env GOARCH).a" -delete \
    && find . -maxdepth 1 -name 'libzstd_*.go' ! -name "libzstd_linux_$(go env GOARCH).go" -delete \
    && cp -a . /opt/gozstd-stage/usr/local/src/gozstd/ \
    && printf '%s\n' "${VERSION}" > /opt/gozstd-stage/usr/local/share/gozstd/VERSION

FROM ${BASE}

ARG VERSION=1.28.1

RUN status=1; \
    for attempt in 1 2 3; do \
      dnf install -y \
        golang gcc glibc-devel \
        make && status=0 && break; \
      sleep 10; \
    done; \
    [ "$status" -eq 0 ] \
    && dnf clean all \
    && rm -rf /var/cache/dnf

COPY --from=builder /opt/gozstd-stage/usr/local/ /usr/local/

ENV GOPATH=/go

RUN mkdir -p /go/src/github.com/valyala \
    && ln -s /usr/local/src/gozstd /go/src/github.com/valyala/gozstd

USER root

CMD ["bash"]
