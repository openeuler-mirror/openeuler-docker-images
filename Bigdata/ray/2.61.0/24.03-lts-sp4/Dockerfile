ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=2.61.0

RUN dnf install -y python3-pip shadow && \
    dnf clean all

RUN pip install --no-cache-dir -i https://pypi.org/simple ray[default]==${VERSION}

RUN groupadd -r ray && useradd -r -m -g ray ray

USER ray
WORKDIR /home/ray

RUN ray get-auth-token --generate

EXPOSE 8265 6379 10001 8000

ENTRYPOINT ["ray"]
CMD ["start", "--head", "--dashboard-host", "0.0.0.0", "--block"]
