ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM ${BASE} AS builder
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=2.22.0
ARG BAZEL_VERSION=7.4.1
# tensorflow-model-server_${VERSION}_all.deb from the upstream apt repository.
ARG TFMS_SHA256=f7beaf0437e832181c09f07eee8971185ffc3d0dd030d7315671fdc0e95a3c5c
# https://github.com/tensorflow/serving/archive/refs/tags/${VERSION}.tar.gz
ARG SERVING_SHA256=1f97496cc0c00983c5b5ddd6fbc0cfd4e61355fe741a39436cc89656664f2888

# Same dependency set as the upstream tensorflow/serving:${VERSION}-devel image.
RUN dnf install -y \
      gcc gcc-c++ make binutils \
      curl ca-certificates tar xz zstd wget \
      git automake libtool pkgconf \
      python3 python3-devel python3-pip python3-setuptools \
      java-11-openjdk-devel java-11-openjdk-headless \
      libcurl-devel freetype-devel libpng-devel zlib-devel \
      zeromq-devel cppzmq-devel \
      lld swig unzip zip vim-common \
      findutils which patch && \
    dnf clean all

RUN set -eux; \
    case "$(uname -m)" in \
      x86_64) bazel_arch=x86_64; bazel_sha=c97f02133adce63f0c28678ac1f21d65fa8255c80429b588aeeba8a1fac6202b ;; \
      aarch64) bazel_arch=arm64; bazel_sha=d7aedc8565ed47b6231badb80b09f034e389c5f2b1c2ac2c55406f7c661d8b88 ;; \
      *) echo "Unsupported architecture: $(uname -m)" >&2; exit 1 ;; \
    esac; \
    curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
      -o /usr/local/bin/bazel \
      "https://github.com/bazelbuild/bazel/releases/download/${BAZEL_VERSION}/bazel-${BAZEL_VERSION}-linux-${bazel_arch}"; \
    echo "${bazel_sha}  /usr/local/bin/bazel" | sha256sum -c -; \
    chmod +x /usr/local/bin/bazel

# x86_64: upstream publishes a prebuilt tensorflow_model_server in its apt
# repository, so the binary is only downloaded and extracted from the deb.
#
# aarch64: upstream publishes no arm64 artifact (no arm64 apt index, the
# release tarball is the only source), so the model server is built from the
# 2.22.0 source. The build uses the hermetic clang toolchain from
# rules_ml_toolchain instead of the system compiler: WORKSPACE only registers
# linux_x86_64_linux_x86_64, so the aarch64 toolchain is added explicitly.
# System gcc 12 cannot build this release (XLA needs C++20 std::span and
# XNNPACK's arm64_sme.cc needs SME intrinsics), while clang 18 from the
# hermetic toolchain can.
#
# third_party/libevent is the exception: serving builds it from a genrule that
# runs autoconf/configure with the container compiler. Compiled against
# openEuler's glibc 2.38 headers, its archive references symbols that do not
# exist in the glibc 2.27 sysroot used by the hermetic toolchain (arc4random,
# strlcpy, __isoc23_*), so the final link fails. The patch compiles libevent
# with the same hermetic clang and sysroot as the rest of the build.
COPY libevent-hermetic-toolchain.patch /tmp/libevent-hermetic-toolchain.patch

RUN set -euxo pipefail; \
    case "$(uname -m)" in \
      x86_64) \
        url="https://storage.googleapis.com/tensorflow-serving-apt/pool/tensorflow-model-server/t/tensorflow-model-server/tensorflow-model-server_${VERSION}_all.deb"; \
        curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 -o /tmp/tensorflow-model-server.deb "${url}"; \
        echo "${TFMS_SHA256}  /tmp/tensorflow-model-server.deb" | sha256sum -c -; \
        mkdir -p /tmp/tensorflow-model-server; \
        cd /tmp/tensorflow-model-server; \
        ar x /tmp/tensorflow-model-server.deb; \
        tar -xf data.tar* usr/bin/tensorflow_model_server; \
        install -Dm0755 usr/bin/tensorflow_model_server /out/tensorflow_model_server ;; \
      aarch64) \
        curl -fSL --connect-timeout 30 --retry 3 --retry-delay 5 \
          -o /tmp/serving.tar.gz \
          "https://github.com/tensorflow/serving/archive/refs/tags/${VERSION}.tar.gz"; \
        echo "${SERVING_SHA256}  /tmp/serving.tar.gz" | sha256sum -c -; \
        mkdir -p /tensorflow-serving; \
        tar -xzf /tmp/serving.tar.gz --strip-components=1 -C /tensorflow-serving; \
        cd /tensorflow-serving; \
        patch -Np1 < /tmp/libevent-hermetic-toolchain.patch; \
        for attempt in 1 2 3; do \
          if bazel build --color=no --curses=no --verbose_failures \
            --copt=-O1 --host_copt=-O1 \
            --extra_toolchains=@rules_ml_toolchain//cc:linux_aarch64_linux_aarch64 \
            tensorflow_serving/model_servers:tensorflow_model_server 2>&1 | tee /tmp/bazel-build.log; then \
            break; \
          fi; \
          if [ "${attempt}" -eq 3 ] || ! grep -Eqi 'error loading|during the fetch|failed to fetch|error downloading|could not resolve|timed out|connection reset|temporary failure' /tmp/bazel-build.log; then \
            exit 1; \
          fi; \
          sleep 15; \
        done; \
        install -Dm0755 bazel-bin/tensorflow_serving/model_servers/tensorflow_model_server /out/tensorflow_model_server ;; \
      *) echo "Unsupported architecture: $(uname -m)" >&2; exit 1 ;; \
    esac

FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=2.22.0

LABEL org.opencontainers.image.title="TensorFlow Serving" \
      org.opencontainers.image.version="${VERSION}" \
      org.opencontainers.image.licenses="Apache-2.0" \
      org.opencontainers.image.source="https://github.com/tensorflow/serving" \
      author="openEuler CloudNative SIG"

# ca-certificates and curl are kept in the runtime image so the health check and
# ad-hoc REST requests work out of the box.
RUN dnf install -y \
      ca-certificates \
      curl \
      libstdc++ && \
    dnf clean all && \
    mkdir -p /models

COPY --from=builder /out/tensorflow_model_server /usr/local/bin/tensorflow_model_server
COPY entrypoint.sh /usr/local/bin/tf_serving_entrypoint.sh

RUN chmod 0755 \
      /usr/local/bin/tensorflow_model_server \
      /usr/local/bin/tf_serving_entrypoint.sh

ENV MODEL_BASE_PATH=/models \
    MODEL_NAME=model

EXPOSE 8500 8501

# Liveness only: the model server process is PID 1 after the entrypoint exec,
# so probe process liveness rather than the REST port, which stays closed
# until a model is mounted.
HEALTHCHECK --interval=30s --timeout=10s --start-period=60s --retries=3 \
    CMD kill -0 1 || exit 1

USER root

ENTRYPOINT ["/usr/local/bin/tf_serving_entrypoint.sh"]
