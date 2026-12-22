ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG TARGETARCH
ARG VERSION=98aa8133a3a45c85d46ddbe5dd85ec9e6ae1d47d

RUN dnf install -y \
      git gcc gcc-c++ make cmake \
      python3 python3-pip python3-devel \
      curl unzip which patch \
      java-11-openjdk-devel \
      libstdc++-devel \
      openssl-devel zlib-devel && \
    dnf clean all

RUN curl -fSL -o /usr/local/bin/bazelisk https://github.com/bazelbuild/bazelisk/releases/download/v1.22.0/bazelisk-linux-${TARGETARCH} && \
    chmod +x /usr/local/bin/bazelisk && \
    ln -s /usr/local/bin/bazelisk /usr/local/bin/bazel

WORKDIR /xla
RUN git clone https://github.com/openxla/xla.git && \
    cd xla && \
    git checkout ${VERSION} && \
    python3 ./configure.py --backend=CPU

CMD ["/bin/bash"]
