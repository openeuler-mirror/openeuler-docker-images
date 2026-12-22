#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

VERSION_FILE="/usr/local/share/abseil-cpp/VERSION"
WORKDIR=""

cleanup() {
    if [[ -n "${WORKDIR}" && -d "${WORKDIR}" ]]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

fail() {
    printf 'FAIL: %s\n' "$*" >&2
}

test_toolchain_available() {
    local tool

    for tool in g++ cmake make; do
        if ! command -v "${tool}" >/dev/null 2>&1; then
            fail "${tool} not found in PATH"
            return 1
        fi
    done
    printf 'PASS: build toolchain available (g++, cmake, make)\n'
}

test_installed_version() {
    local output rc

    if [[ ! -f "${VERSION_FILE}" ]]; then
        fail "version file not found: ${VERSION_FILE}"
        return 1
    fi

    if output="$(cat "${VERSION_FILE}" 2>&1)"; then
        :
    else
        rc=$?
        fail "reading ${VERSION_FILE} exited ${rc}: ${output}"
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        fail "version mismatch: expected=<${EXPECTED_VERSION}> actual=<${output}>"
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${output}"
}

test_library_function() {
    local src="${WORKDIR}/absl_probe.cc"
    local build_dir="${WORKDIR}/build"
    local bin="${WORKDIR}/absl_probe"
    local output rc

    cat > "${WORKDIR}/CMakeLists.txt" <<'EOF'
cmake_minimum_required(VERSION 3.16)
project(absl_probe CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(absl REQUIRED)

add_executable(absl_probe absl_probe.cc)
target_link_libraries(absl_probe absl::strings)
EOF

    cat > "${src}" <<'EOF'
#include <cstdio>
#include <string>
#include <vector>

#include "absl/strings/numbers.h"
#include "absl/strings/str_cat.h"
#include "absl/strings/str_join.h"

int main() {
  std::vector<std::string> parts = {"foo", "bar", "baz"};
  std::string joined = absl::StrJoin(parts, "-");
  std::string cat = absl::StrCat("absl-", 2026);

  int value = 0;
  if (!absl::SimpleAtoi("42", &value) || value != 42) {
    std::fprintf(stderr, "SimpleAtoi failed for valid input\n");
    return 1;
  }
  int rejected = 0;
  if (absl::SimpleAtoi("not-a-number", &rejected)) {
    std::fprintf(stderr, "SimpleAtoi accepted invalid input\n");
    return 1;
  }

  std::printf("ABSL_OK:%s|%s|%d\n", joined.c_str(), cat.c_str(), value);
  return 0;
}
EOF

    if output="$(cmake -S "${WORKDIR}" -B "${build_dir}" \
            -DCMAKE_BUILD_TYPE=Release \
            -DCMAKE_PREFIX_PATH=/usr/local 2>&1)"; then
        :
    else
        rc=$?
        fail "cmake configure failed (exit ${rc}): ${output}"
        return 1
    fi

    if output="$(cmake --build "${build_dir}" 2>&1)"; then
        :
    else
        rc=$?
        fail "cmake build failed (exit ${rc}): ${output}"
        return 1
    fi

    if output="$("${build_dir}/absl_probe" 2>&1)"; then
        :
    else
        rc=$?
        fail "absl_probe exited ${rc}: ${output}"
        return 1
    fi

    if [[ "${output}" != "ABSL_OK:foo-bar-baz|absl-2026|42" ]]; then
        fail "unexpected absl_probe output: ${output}"
        return 1
    fi

    printf 'PASS: compiled and ran program using installed Abseil libraries\n'
}

main() {
    local failures=0

    WORKDIR="$(mktemp -d)"
    if [[ ! -d "${WORKDIR}" ]]; then
        printf 'FAIL: cannot create temporary working directory\n' >&2
        return 1
    fi

    if ! test_toolchain_available; then
        failures=$((failures + 1))
    fi
    if ! test_installed_version; then
        failures=$((failures + 1))
    fi
    if ! test_library_function; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
