ARG BASE=openeuler/openeuler:24.03-lts-sp4
ARG FDB_VERSION=7.3.77

FROM foundationdb/foundationdb:${FDB_VERSION} AS fdb
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

FROM ${BASE}
# autopilot: refresh dnf metadata
RUN rm -rf /var/cache/dnf /var/cache/yum \
    && (dnf clean all 2>/dev/null || yum clean all 2>/dev/null || true) \
    && mkdir -p /etc/dnf \
    && (grep -qxF skip_if_unavailable=True /etc/dnf/dnf.conf 2>/dev/null \
        || echo skip_if_unavailable=True >> /etc/dnf/dnf.conf)

ARG VERSION=aa790ac
ARG FDB_VERSION=7.3.77

RUN yum -y install --setopt=timeout=60 cmake meson ninja-build pkgconf libuv-devel lz4-devel xz-devel double-conversion-devel libdwarf-devel libaio-devel gflags-devel glog-devel gtest-devel gmock-devel llvm-toolset-18 llvm-toolset-18-clang llvm-toolset-18-lld llvm-toolset-18-clang-devel llvm-toolset-18-compiler-rt llvm-toolset-18-clang-tools-extra gperftools-devel libevent-devel git wget curl tar gzip bzip2 unzip xz file gcc gcc-c++ make fuse3-devel openssl-devel boost-devel libatomic autoconf automake libtool m4 gettext patch rdma-core-devel numactl-devel python3-devel python3-pip bzip2-devel libcap-devel libnl3-devel libpq-devel libsodium-devel snappy-devel nasm zlib-devel && \
    yum clean all

RUN ARCH=$(uname -m) && \
    case "$ARCH" in \
        x86_64|amd64) RUSTUP_ARCH=x86_64-unknown-linux-gnu; RUSTUP_SHA256=dd881cd289f588cae10e098b675fe77e2dc66cba7246a2ef2381f33a0f363c13 ;; \
        aarch64|arm64) RUSTUP_ARCH=aarch64-unknown-linux-gnu; RUSTUP_SHA256=62688ed6e38d7331725d3d7d6029811188350be85d74f07f6edf22929a8a9125 ;; \
        *) echo "Unsupported architecture: $ARCH" >&2; exit 1 ;; \
    esac && \
    curl -fsSL --proto '=https' --tlsv1.2 --retry 5 --retry-delay 3 -o /tmp/rustup-init "https://static.rust-lang.org/rustup/archive/1.29.4/${RUSTUP_ARCH}/rustup-init" && \
    echo "${RUSTUP_SHA256}  /tmp/rustup-init" | sha256sum -c - && \
    chmod +x /tmp/rustup-init && \
    /tmp/rustup-init -y --default-toolchain 1.100.1 && \
    rm -f /tmp/rustup-init

ENV PATH="/root/.cargo/bin:${PATH}"

COPY --from=fdb /usr/bin/fdbcli /usr/bin/fdbcli
COPY --from=fdb /usr/lib/libfdb_c.so /usr/lib64/libfdb_c.so

RUN git config --global http.postBuffer 524288000 && \
    git clone https://github.com/deepseek-ai/3fs /tmp/3fs && \
    git -C /tmp/3fs checkout ${VERSION} && \
    git -C /tmp/3fs submodule update --init --recursive && \
    ARCH=$(uname -m) && \
    ln -sf /usr/lib64/libatomic.so.1 /usr/lib64/libatomic.so && \
    ln -sf /opt/openEuler/llvm-toolset-18/root/usr/lib64/libclang.so* /usr/lib64/ && \
    curl -fsSL --retry 5 -o /usr/share/cmake/Modules/CMakeDetermineCompileFeatures.cmake https://raw.githubusercontent.com/Kitware/CMake/v3.29.6/Modules/CMakeDetermineCompileFeatures.cmake && \
    echo "4ad0fcf5035b6fa3c3f69509619cdb829fc9805b9ddbc5f0635ed7bc5b7a7010  /usr/share/cmake/Modules/CMakeDetermineCompileFeatures.cmake" | sha256sum -c - && \
    mkdir -p /usr/lib64/clang/18/lib/linux && \
    for f in /usr/lib64/clang/18/lib/${ARCH}-openEuler-linux-gnu/*.a /usr/lib64/clang/18/lib/${ARCH}-openEuler-linux-gnu/*.o; do \
        ln -sf "$f" "/usr/lib64/clang/18/lib/linux/$(basename $f)" 2>/dev/null || true; \
    done && \
    ln -sf /usr/lib64/clang/18/lib/${ARCH}-openEuler-linux-gnu/libclang_rt.builtins.a /usr/lib64/clang/18/lib/linux/libclang_rt.builtins-${ARCH}.a && \
    JOBS=$(nproc) && \
    if [ "$JOBS" -lt 8 ]; then JOBS=8; fi && \
    if [ "$JOBS" -gt 16 ]; then JOBS=16; fi && \
    cmake -S /tmp/3fs -B /tmp/3fs/build -G Ninja \
        -DCMAKE_CXX_COMPILER=/usr/bin/clang++-18 \
        -DCMAKE_C_COMPILER=/usr/bin/clang-18 \
        -DCMAKE_BUILD_TYPE=Release \
        -DCMAKE_EXPORT_COMPILE_COMMANDS=ON \
        -DBUILD_TESTING=OFF \
        -DHF3FS_SHUFFLE_METHOD=g++11 \
        -DHF3FS_DEPENDENCY_BUILD_JOBS="$JOBS" \
        -DHF3FS_ARROW_BUILD_JOBS="$JOBS" && \
    cmake --build /tmp/3fs/build -j "$JOBS" && \
    mkdir -p /opt/3fs/bin /opt/3fs/etc /opt/3fs/lib /var/log/3fs && \
    cp /tmp/3fs/build/bin/* /opt/3fs/bin/ && \
    cp /tmp/3fs/build/third_party/jemalloc/lib/libjemalloc.so.2 /opt/3fs/lib/ && \
    cp /tmp/3fs/build/fdb-dependencies/client-pkg/usr/lib/libfdb_c.so /opt/3fs/lib/ && \
    if [ -d /tmp/3fs/deploy/systemd ]; then cp /tmp/3fs/deploy/systemd/*.service /usr/lib/systemd/system/ 2>/dev/null || true; fi && \
    ls -l /opt/3fs/bin && \
    test -x /opt/3fs/bin/mgmtd_main && \
    rm -rf /tmp/3fs

RUN yum -y remove wget gcc gcc-c++ make git autoconf automake libtool m4 gettext patch cmake meson ninja-build pkgconf libuv-devel lz4-devel xz-devel double-conversion-devel libdwarf-devel libaio-devel gflags-devel glog-devel gtest-devel gmock-devel gperftools-devel libevent-devel fuse3-devel openssl-devel boost-devel rdma-core-devel numactl-devel python3-devel python3-pip bzip2-devel libcap-devel libnl3-devel libpq-devel libsodium-devel snappy-devel nasm zlib-devel llvm-toolset-18 llvm-toolset-18-clang llvm-toolset-18-lld llvm-toolset-18-clang-devel llvm-toolset-18-compiler-rt llvm-toolset-18-clang-tools-extra && \
    rm -rf /root/.cargo /root/.rustup /usr/lib64/clang/18 /opt/openEuler/llvm-toolset-18 && \
    rm -f /usr/lib64/libclang.so* /usr/share/cmake/Modules/CMakeDetermineCompileFeatures.cmake && \
    yum clean all

RUN yum -y install fuse3-libs openssl-libs lz4 xz-libs double-conversion libdwarf libunwind libaio gflags glog gperftools boost-filesystem boost-system boost-program-options libuv libatomic snappy libsodium numactl-libs libibverbs libpq && \
    yum clean all

ENV LD_LIBRARY_PATH=/opt/3fs/lib:/usr/local/lib

EXPOSE 8000 10000

WORKDIR /opt/3fs
VOLUME ["/opt/3fs/etc", "/var/log/3fs", "/opt/3fs/data"]

ENTRYPOINT ["/opt/3fs/bin/mgmtd_main"]
CMD ["--cfg", "/opt/3fs/etc/mgmtd_main_launcher.toml"]
