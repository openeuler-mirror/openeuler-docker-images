FROM openeuler/openeuler:24.03-lts-sp4 AS builder
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=1.0.1

RUN dnf install -y python3-pip && \
    dnf clean all

RUN pip3 install --no-cache-dir \
      --timeout 60 \
      --retries 3 \
      -i https://pypi.org/simple \
      --target /opt/python-packages \
      "tokenizers==${VERSION}"

FROM openeuler/openeuler:24.03-lts-sp4
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ENV PYTHONPATH=/opt/python-packages

COPY --from=builder /opt/python-packages /opt/python-packages

USER root

CMD ["python3"]
