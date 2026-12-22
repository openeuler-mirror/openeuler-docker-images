ARG BASE=openeuler/go:1.25.6-oe2403sp4

FROM ${BASE} AS builder

ARG VERSION=1.6.5

RUN dnf install -y \
      git ca-certificates \
    && dnf clean all \
    && rm -rf /var/cache/dnf

WORKDIR /src

RUN git clone --depth 1 --branch v${VERSION} https://github.com/tinylib/msgp.git . \
    && go mod download \
    && CGO_ENABLED=0 GOOS=linux go build -buildvcs=true -trimpath -o /usr/local/bin/msgp .

FROM ${BASE}

ARG VERSION=1.6.5

RUN mkdir -p /usr/local/share/msgp

COPY --from=builder /usr/local/bin/msgp /usr/local/bin/msgp
COPY --from=builder /src/LICENSE /usr/local/share/msgp/LICENSE

RUN printf '%s\n' "${VERSION}" > /usr/local/share/msgp/VERSION

ENV VERSION=${VERSION}

WORKDIR /workspace

USER root

CMD ["bash"]
