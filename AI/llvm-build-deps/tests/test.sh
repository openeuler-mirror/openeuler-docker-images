#!/bin/bash
# KunpengTest: version-evidence=upstream

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

APP_NAME="llvm-build-deps"
TMP_DIR=""

cleanup() {
    if [ -n "${TMP_DIR}" ] && [ -d "${TMP_DIR}" ]; then
        rm -rf "${TMP_DIR}"
    fi
}
trap cleanup EXIT

test_toolchain_commands() {
    local cmd missing=0
    for cmd in gcc g++ make cmake python3 ar ld makeinfo python3-config; do
        if command -v "${cmd}" >/dev/null 2>&1; then
            printf 'PASS: command %s available at %s\n' "${cmd}" "$(command -v "${cmd}")"
        else
            printf 'FAIL: command %s not found\n' "${cmd}"
            missing=$((missing + 1))
        fi
    done
    if [ "${missing}" -ne 0 ]; then
        return 1
    fi
    return 0
}

test_cmake_cpp_build() {
    local build_dir="${TMP_DIR}/cmake-build" output rc
    mkdir -p "${build_dir}/src"
    cat > "${build_dir}/src/CMakeLists.txt" <<'CMAKE'
cmake_minimum_required(VERSION 3.16)
project(llvm_build_deps_check C CXX)
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
find_package(OpenSSL REQUIRED)
find_package(Curses REQUIRED)
find_library(ZSTD_LIBRARY zstd REQUIRED)
find_path(ZSTD_INCLUDE_DIR zstd.h REQUIRED)
add_executable(check main.cpp)
target_include_directories(check PRIVATE ${ZSTD_INCLUDE_DIR} ${CURSES_INCLUDE_DIRS})
target_link_libraries(check PRIVATE OpenSSL::Crypto ${ZSTD_LIBRARY} ${CURSES_LIBRARIES} atomic)
target_compile_options(check PRIVATE -Wall -Wextra)
target_link_options(check PRIVATE -static-libstdc++)
CMAKE
    cat > "${build_dir}/src/main.cpp" <<'CPP'
#include <cstdio>
#include <cstring>
#include <string>
#include <thread>
#include <vector>

#include <curses.h>
#include <openssl/crypto.h>
#include <openssl/sha.h>
#include <zstd.h>

int main() {
    const char *input = "llvm-build-deps";
    unsigned char digest[SHA256_DIGEST_LENGTH];
    SHA256(reinterpret_cast<const unsigned char *>(input), std::strlen(input), digest);

    std::string compressed(ZSTD_compressBound(std::strlen(input)), '\0');
    const size_t compressed_size = ZSTD_compress(compressed.data(), compressed.size(), input, std::strlen(input), 3);
    if (ZSTD_isError(compressed_size)) {
        std::fprintf(stderr, "zstd compress failed\n");
        return 1;
    }
    compressed.resize(compressed_size);
    std::string restored(std::strlen(input), '\0');
    const size_t restored_size = ZSTD_decompress(restored.data(), restored.size(), compressed.data(), compressed.size());
    if (ZSTD_isError(restored_size) || restored != input) {
        std::fprintf(stderr, "zstd roundtrip failed\n");
        return 1;
    }

    const char *curses_version_string = curses_version();
    if (curses_version_string == nullptr || curses_version_string[0] == '\0') {
        std::fprintf(stderr, "curses version unavailable\n");
        return 1;
    }

    int counter = 0;
    std::vector<std::thread> threads;
    for (int i = 0; i < 2; ++i) {
        threads.emplace_back([&counter]() {
            for (int j = 0; j < 1000; ++j) {
                counter += 1;
            }
        });
    }
    for (auto &thread : threads) {
        thread.join();
    }
    if (counter != 2000) {
        std::fprintf(stderr, "thread test failed: %d\n", counter);
        return 1;
    }

    std::printf("openssl=%s zstd=%u curses=%s sha256_prefix=%02x%02x threads=%d\n",
                OpenSSL_version(OPENSSL_VERSION_STRING), ZSTD_versionNumber(), curses_version_string,
                digest[0], digest[1], counter);
    return 0;
}
CPP

    if ! cmake -S "${build_dir}/src" -B "${build_dir}/build" -DCMAKE_BUILD_TYPE=Release >/dev/null 2>&1; then
        printf 'FAIL: cmake configure failed\n'
        return 1
    fi
    if ! cmake --build "${build_dir}/build" -j"$(nproc)" >/dev/null 2>&1; then
        printf 'FAIL: cmake build failed\n'
        return 1
    fi
    if output="$("${build_dir}/build/check" 2>&1)"; then
        printf 'PASS: cmake C++ build and runtime check: %s\n' "${output}"
        return 0
    else
        rc=$?
        printf 'FAIL: cmake C++ runtime check exited %s: %s\n' "${rc}" "${output}"
        return 1
    fi
}

test_python_development() {
    local build_dir="${TMP_DIR}/python-build" output expected rc
    mkdir -p "${build_dir}"
    cat > "${build_dir}/embed.c" <<'C'
#include <stdio.h>
#include <Python.h>

int main(void) {
    Py_Initialize();
    printf("%s\n", Py_GetVersion());
    Py_Finalize();
    return 0;
}
C
    if ! gcc "${build_dir}/embed.c" $(python3-config --includes) $(python3-config --embed --ldflags) -o "${build_dir}/embed" >/dev/null 2>&1; then
        printf 'FAIL: failed to compile against Python.h\n'
        return 1
    fi
    expected="$(python3 -c 'import platform; print(platform.python_version())')"
    if output="$("${build_dir}/embed" 2>&1)"; then
        if [[ "${output}" == "${expected}"* ]]; then
            printf 'PASS: python3 development headers usable: %s\n' "${output}"
            return 0
        fi
        printf 'FAIL: embedded python version mismatch: expected prefix <%s> actual <%s>\n' "${expected}" "${output}"
        return 1
    else
        rc=$?
        printf 'FAIL: embedded python check exited %s: %s\n' "${rc}" "${output}"
        return 1
    fi
}

test_sanitizers() {
    local build_dir="${TMP_DIR}/sanitizer-build" output rc
    mkdir -p "${build_dir}"
    cat > "${build_dir}/sanitize.cpp" <<'CPP'
#include <cstdio>
#include <vector>

int main() {
    std::vector<int> values{1, 2, 3};
    int sum = 0;
    for (int value : values) {
        sum += value;
    }
    std::printf("sanitizer_sum=%d\n", sum);
    return sum == 6 ? 0 : 1;
}
CPP
    if ! g++ -std=c++17 -fsanitize=address,undefined -fno-omit-frame-pointer "${build_dir}/sanitize.cpp" -o "${build_dir}/sanitize" >/dev/null 2>&1; then
        printf 'FAIL: failed to compile with address and undefined sanitizers\n'
        return 1
    fi
    if output="$("${build_dir}/sanitize" 2>&1)"; then
        printf 'PASS: sanitizer toolchain runtime check: %s\n' "${output}"
        return 0
    else
        rc=$?
        printf 'FAIL: sanitizer runtime check exited %s: %s\n' "${rc}" "${output}"
        return 1
    fi
}

test_static_libraries() {
    local missing=0 lib path
    for lib in libstdc++.a libasan.so libubsan.so liblsan.so libatomic.so libzstd.so libncurses.so libssl.so libcrypto.so; do
        path="$(g++ -print-file-name="${lib}" 2>/dev/null || true)"
        if [ -z "${path}" ] || [ "${path}" = "${lib}" ] || [ ! -e "${path}" ]; then
            printf 'FAIL: expected development file missing: %s\n' "${lib}"
            missing=$((missing + 1))
        fi
    done
    if [ "${missing}" -ne 0 ]; then
        return 1
    fi
    printf 'PASS: required static and shared development libraries present\n'
    return 0
}

main() {
    local failures=0

    TMP_DIR="$(mktemp -d)" || {
        printf 'FAIL: unable to create temporary directory\n'
        return 1
    }

    test_toolchain_commands || failures=$((failures + 1))
    test_static_libraries || failures=$((failures + 1))
    test_cmake_cpp_build || failures=$((failures + 1))
    test_python_development || failures=$((failures + 1))
    test_sanitizers || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"
