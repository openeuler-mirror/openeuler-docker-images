ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=2.6.0

RUN dnf install -y --setopt=install_weak_deps=False \
      curl ca-certificates \
      python3-pip \
    && dnf clean all \
    && rm -rf /var/cache/dnf

WORKDIR /opt

RUN arch="$(uname -m)" && \
    case "${arch}" in \
      x86_64) wheel_arch="x86_64" ;; \
      aarch64) wheel_arch="aarch64" ;; \
      *) echo "Unsupported architecture: ${arch}" >&2; exit 1 ;; \
    esac && \
    wheel="simpleitk-${VERSION}-cp311-abi3-manylinux_2_28_${wheel_arch}.whl" && \
    curl -fSL --connect-timeout 30 --max-time 120 --retry 3 --retry-delay 5 \
      -o /opt/SHA256SUMS \
      https://github.com/SimpleITK/SimpleITK/releases/download/v${VERSION}/SHA256SUMS && \
    curl -fSL --connect-timeout 30 --max-time 900 --retry 3 --retry-delay 5 \
      -o /opt/${wheel} \
      https://github.com/SimpleITK/SimpleITK/releases/download/v${VERSION}/${wheel} && \
    grep "  ${wheel}$" /opt/SHA256SUMS > /opt/${wheel}.sha256 && \
    sha256sum -c /opt/${wheel}.sha256 && \
    pip install --no-cache-dir --no-index --no-deps --target=/opt/simpleitk /opt/${wheel} && \
    rm -f /opt/${wheel} /opt/${wheel}.sha256 /opt/SHA256SUMS

RUN mkdir -p /opt/licenses && \
    curl -fSL --connect-timeout 30 --max-time 120 --retry 3 --retry-delay 5 \
      -o /opt/licenses/LICENSE \
      https://raw.githubusercontent.com/SimpleITK/SimpleITK/v${VERSION}/LICENSE && \
    curl -fSL --connect-timeout 30 --max-time 120 --retry 3 --retry-delay 5 \
      -o /opt/licenses/NOTICE \
      https://raw.githubusercontent.com/SimpleITK/SimpleITK/v${VERSION}/NOTICE

FROM ${BASE}

ARG VERSION=2.6.0

RUN dnf install -y --setopt=install_weak_deps=False \
      python3 python3-pip python3-numpy \
      libgomp libstdc++ ca-certificates \
    && dnf clean all \
    && rm -rf /var/cache/dnf

COPY --from=builder /opt/simpleitk /opt/simpleitk
COPY --from=builder /opt/licenses/ /usr/local/share/licenses/simpleitk/

ENV PYTHONPATH=/opt/simpleitk

RUN python3 -c "import SimpleITK as sitk; assert sitk.Version_VersionString() == '${VERSION}'"

WORKDIR /workspace

USER root

CMD ["bash"]
