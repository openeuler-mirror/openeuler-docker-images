#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WORK_DIR=""
BUILD_DIR=""
PROBE_BIN=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_cmake_package_and_build() {
    local output rc

    if [[ ! "${EXPECTED_VERSION}" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
        printf 'FAIL: EXPECTED_VERSION is not a semantic version: %s\n' "${EXPECTED_VERSION}" >&2
        return 1
    fi

    WORK_DIR="$(mktemp -d)" || {
        printf 'FAIL: cannot create temporary directory\n' >&2
        return 1
    }
    BUILD_DIR="${WORK_DIR}/build"

    cat > "${WORK_DIR}/CMakeLists.txt" <<'CMAKE'
cmake_minimum_required(VERSION 3.16)
project(fmt_probe CXX)
find_package(fmt REQUIRED)
add_executable(fmt_probe main.cc)
target_link_libraries(fmt_probe PRIVATE fmt::fmt)
CMAKE

    cat > "${WORK_DIR}/main.cc" <<'CPP'
#include <fmt/base.h>
#include <fmt/format.h>
#include <cstdio>
#include <string>

int main(int argc, char** argv) {
  if (argc > 1 && std::string(argv[1]) == "version") {
    std::printf("%d\n", FMT_VERSION);
    return 0;
  }
  std::string s = fmt::format("The answer is {}.", 42);
  fmt::print("{}\n", s);
  return 0;
}
CPP

    if output="$(cmake -S "${WORK_DIR}" -B "${BUILD_DIR}" -DCMAKE_BUILD_TYPE=Release 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: cmake configure exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if output="$(cmake --build "${BUILD_DIR}" -j"$(nproc)" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: cmake build exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    PROBE_BIN="${BUILD_DIR}/fmt_probe"
    if [[ ! -x "${PROBE_BIN}" ]]; then
        printf 'FAIL: compiled probe binary missing: %s\n' "${PROBE_BIN}" >&2
        return 1
    fi

    printf 'PASS: installed fmt CMake package configured and linked a program\n'
}

test_version() {
    local major minor patch expected_code output rc

    if [[ -z "${PROBE_BIN}" || ! -x "${PROBE_BIN}" ]]; then
        printf 'FAIL: probe binary unavailable for version check\n' >&2
        return 1
    fi

    IFS=. read -r major minor patch <<< "${EXPECTED_VERSION}"
    expected_code="$(printf '%d%02d%02d' "$((10#${major}))" "$((10#${minor}))" "$((10#${patch}))")"

    if output="$("${PROBE_BIN}" version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: version probe exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${expected_code}" ]]; then
        printf 'FAIL: FMT_VERSION mismatch for %s: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${expected_code}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact installed fmt version: %s (FMT_VERSION=%s)\n' \
        "${EXPECTED_VERSION}" "${output}"
}

test_core_format() {
    local output rc expected="The answer is 42."

    if [[ -z "${PROBE_BIN}" || ! -x "${PROBE_BIN}" ]]; then
        printf 'FAIL: probe binary unavailable for format check\n' >&2
        return 1
    fi

    if output="$("${PROBE_BIN}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: format probe exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${expected}" ]]; then
        printf 'FAIL: fmt::format result mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${output}" >&2
        return 1
    fi

    printf 'PASS: fmt::format and fmt::print produced expected output: %s\n' "${output}"
}

main() {
    local failures=0

    if ! test_cmake_package_and_build; then
        failures=$((failures + 1))
    fi
    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_core_format; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
