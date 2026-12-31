ARG BASE=openeuler/openeuler:24.03-lts-sp5
FROM ${BASE} AS builder
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG TARGETARCH
ARG VERSION=1.3.6

RUN dnf install -y \
      python3-pip && \
    dnf clean all

RUN pip install --no-cache-dir --prefix=/usr/local -i https://pypi.org/simple langgraph==${VERSION}

FROM ${BASE}
COPY --from=builder /usr/local /usr/local
