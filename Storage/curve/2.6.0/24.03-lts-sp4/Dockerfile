ARG BASE=openeuler/openeuler:24.03-lts-sp4
FROM $BASE
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=2.6.0
ARG TAG=v2.6.0-latest
ARG COMMIT=0897e58fcec3c788d52e1f391592a2c9f6bdc8f6

ENV CURVE_VERSION=${VERSION}

RUN yum install -y make gcc gcc-c++ patch git wget unzip tar which findutils \
    java-1.8.0-openjdk-devel java-11-openjdk-devel \
    libcurl-devel libnl3-devel python3-devel libunwind-devel \
    zlib-devel openssl-devel uuid-devel libuuid-devel python3-wheel \
    protobuf-compiler protobuf-devel golang musl-gcc musl-libc-static bison flex \
    libevent-devel libaio-devel snappy-devel lz4-devel numactl-devel cmake && \
    ln -sf /usr/bin/python3 /usr/bin/python && \
    yum clean all
ENV JAVA_HOME=/usr/lib/jvm/java-11-openjdk
ENV GOPATH=/usr/local/go
ENV GOBIN=/usr/local/go/bin
ENV GOPROXY=https://goproxy.cn,direct
ENV PATH=/usr/local/go/bin:$PATH

WORKDIR /opt

RUN git clone https://github.com/albertito/libfiu.git && \
    cd libfiu && \
    git checkout -b libfiu-1.00 1.00 && \
    make -j"$(nproc)" && make install && ldconfig && \
    cd / && rm -rf /opt/libfiu

RUN arch="$(uname -m)"; \
    case "$arch" in \
        x86_64) bazel_arch=x86_64 ;; \
        aarch64) bazel_arch=arm64 ;; \
        *) echo "unsupported architecture: $arch" >&2; exit 1 ;; \
    esac; \
    wget -q -O /usr/local/bin/bazel "https://github.com/bazelbuild/bazel/releases/download/4.2.2/bazel-4.2.2-linux-${bazel_arch}" && \
    chmod +x /usr/local/bin/bazel && \
    bazel version

RUN git clone https://github.com/opencurve/curve.git && \
    cd curve && \
    git checkout "${TAG}" && \
    test "$(git rev-parse HEAD)" = "${COMMIT}"

RUN cd /opt/curve && \
    wget -q -O thirdparties/brpc/fix-gcc11.patch https://raw.githubusercontent.com/opencurve/curve/b71f94469597492b4fcef590cb11e729a003ebb9/thirdparties/brpc/fix-gcc11.patch && \
    wget -q -O thirdparties/brpc/arm64.patch https://raw.githubusercontent.com/opencurve/curve/arm64/thirdparties/brpc/arm64.patch && \
    wget -q -O thirdparties/brpc/root_BUILD.patch https://raw.githubusercontent.com/opencurve/curve/arm64/thirdparties/brpc/root_BUILD.patch && \
    mkdir -p thirdparties/braft && \
    printf '%s' 'ZGlmZiAtLWdpdCBhL0JVSUxEIGIvQlVJTEQKLS0tIGEvQlVJTEQKKysrIGIvQlVJTEQKQEAgLTIwLDEyICsyMCwxMCBAQAogICAgICAgICAiLURHRkxBR1M9Z2ZsYWdzIiwKICAgICAgICAgIi1ET1NfTElOVVgiLAogICAgICAgICAiLURTTkFQUFkiLAotICAgICAgICAiLURIQVZFX1NTRTQyIiwKICAgICAgICAgIi1ETkRFQlVHIiwKICAgICAgICAgIi1EX19TVERDX0ZPUk1BVF9NQUNST1MiLAogICAgICAgICAiLWZuby1vbWl0LWZyYW1lLXBvaW50ZXIiLAogICAgICAgICAiLW1vbWl0LWxlYWYtZnJhbWUtcG9pbnRlciIsCi0gICAgICAgICItbXNzZTQuMiIsCiAgICAgICAgICItcHRocmVhZCIsCiAgICAgICAgICItV3NpZ24tY29tcGFyZSIsCiAgICAgICAgICItV25vLXVudXNlZC1wYXJhbWV0ZXIiLAo=' | base64 -d > thirdparties/braft/arm64.patch && \
    sed -i 's#    commit = "d12de388c97998f5ccd5cb97ed0da728815ef438",#    commit = "d12de388c97998f5ccd5cb97ed0da728815ef438",\n    patches = ["//:thirdparties/braft/arm64.patch"],\n    patch_args = ["-p1"],#' WORKSPACE && \
    sed -i 's#patches = \["//:thirdparties/brpc/brpc.patch"\]#patches = ["//:thirdparties/brpc/brpc.patch", "//:thirdparties/brpc/fix-gcc11.patch", "//:thirdparties/brpc/arm64.patch", "//:thirdparties/brpc/root_BUILD.patch"]#' WORKSPACE && \
    sed -i '/"-DHAVE_SSE42",/d; /"-msse4.2",/d; /^    "-Werror",$/d' copts.bzl && \
    GOARCH="$(uname -m | sed 's/aarch64/arm64/;s/x86_64/amd64/')" && \
    sed -i "s#linux-amd64#linux-${GOARCH}#g" thirdparties/etcdclient/Makefile && \
    sed -i 's|#include <stdint.h>|#include <ctime>\n#include <stdint.h>|' src/common/timeutility.h nebd/src/common/timeutility.h

RUN cd /opt/curve && \
    bash util/build.sh --stor=bs --only='^//(src|tools|nebd/src|nbd/src)(/|:)' --dep=1 --release=1

RUN cd /opt/curve && \
    make install stor=bs prefix=/usr/local/curvebs && \
    cp thirdparties/etcdclient/libetcdclient.so /usr/local/lib/ && \
    ldconfig && \
    ln -sf /usr/local/curvebs/tools-v2/sbin/curve /usr/local/bin/curve

ENV PATH=/usr/local/curvebs/tools-v2/sbin:$PATH

CMD ["/usr/local/curvebs/tools-v2/sbin/curve", "--version"]
