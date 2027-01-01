ARG BASE=openeuler/openeuler:24.03-lts-sp5
FROM ${BASE} AS builder

ARG TARGETARCH
ARG VERSION=0.132

RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 --output /tmp/karma-linux-${TARGETARCH}.tar.gz https://github.com/prymitive/karma/releases/download/v${VERSION}/karma-linux-${TARGETARCH}.tar.gz && \
    curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 --output /tmp/sha512sum.txt https://github.com/prymitive/karma/releases/download/v${VERSION}/sha512sum.txt && \
    grep " karma-linux-${TARGETARCH}.tar.gz$" /tmp/sha512sum.txt > /tmp/karma.sha512 && \
    cd /tmp && \
    sha512sum -c karma.sha512 && \
    tar -zxvf karma-linux-${TARGETARCH}.tar.gz -C /usr/bin/ && \
    mv /usr/bin/karma-linux-${TARGETARCH} /usr/bin/karma && \
    chmod +x /usr/bin/karma && \
    rm -rf /tmp/karma-linux-${TARGETARCH}.tar.gz /tmp/sha512sum.txt /tmp/karma.sha512

FROM ${BASE}

COPY --from=builder /usr/bin/karma /usr/bin/karma

EXPOSE 8080
HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 CMD curl -fsS http://127.0.0.1:8080/health | grep -q Pong || exit 1
ENTRYPOINT ["karma"]
