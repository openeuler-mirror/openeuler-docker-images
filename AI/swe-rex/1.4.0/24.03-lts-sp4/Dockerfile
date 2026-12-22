ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder

ARG VERSION=1.4.0
ARG SOURCE_SHA256=cd88ffc4ee5f9b2fd0bdde9046c8e4f15dc182c177b36a60bf8184f9d1343e89

RUN dnf install -y \
      python3-pip python3-setuptools python3-wheel \
      curl tar && \
    dnf clean all

WORKDIR /build

RUN curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o swe-rex.tar.gz \
      https://github.com/SWE-agent/SWE-ReX/archive/refs/tags/v${VERSION}.tar.gz && \
    echo "${SOURCE_SHA256}  swe-rex.tar.gz" | sha256sum -c - && \
    tar -xzf swe-rex.tar.gz && \
    pip3 install --no-cache-dir --no-build-isolation \
      --root=/install --prefix=/usr \
      --retries 5 --timeout 60 \
      -i https://pypi.org/simple \
      fastapi==0.168.2 \
      uvicorn==0.58.0 \
      requests==2.34.2 \
      pydantic==2.14.4 \
      pexpect==4.9.0 \
      bashlex==0.18 \
      python-multipart==0.0.36 \
      rich==15.0.0 \
      ./SWE-ReX-${VERSION}

FROM ${BASE}

ARG VERSION=1.4.0

LABEL author="openEuler CloudNative SIG" description="SWE-ReX sandboxed command execution runtime"

RUN dnf install -y \
      python3 && \
    dnf clean all

COPY --from=builder /install/usr /usr
COPY --from=builder /build/SWE-ReX-${VERSION}/LICENSE.txt /LICENSE

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

EXPOSE 8000

RUN swerex-remote --version

USER root
