#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local config_file="" candidate actual

    for candidate in \
        /usr/local/lib/cmake/GTest/GTestConfigVersion.cmake \
        /usr/local/lib64/cmake/GTest/GTestConfigVersion.cmake; do
        if [[ -f "${candidate}" ]]; then
            config_file="${candidate}"
            break
        fi
    done

    if [[ -z "${config_file}" ]]; then
        printf 'FAIL: GTestConfigVersion.cmake not found under /usr/local/lib*/cmake/GTest\n' >&2
        return 1
    fi

    actual="$(sed -n 's/^set(PACKAGE_VERSION "\(.*\)")$/\1/p' "${config_file}" | head -n 1)"
    if [[ -z "${actual}" ]]; then
        printf 'FAIL: could not parse PACKAGE_VERSION from %s\n' "${config_file}" >&2
        return 1
    fi

    if [[ "${actual}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s> source=%s\n' \
            "${EXPECTED_VERSION}" "${actual}" "${config_file}" >&2
        return 1
    fi

    printf 'PASS: exact GTest package version: %s\n' "${actual}"
}

test_compile_and_run() {
    local output rc

    if ! command -v cmake >/dev/null 2>&1; then
        printf 'FAIL: cmake not found in runtime image\n' >&2
        return 1
    fi
    if ! command -v g++ >/dev/null 2>&1; then
        printf 'FAIL: g++ not found in runtime image\n' >&2
        return 1
    fi

    WORK_DIR="$(mktemp -d)" || {
        printf 'FAIL: mktemp failed\n' >&2
        return 1
    }

    cat > "${WORK_DIR}/CMakeLists.txt" <<'EOF'
cmake_minimum_required(VERSION 3.16)
project(gtest_functional LANGUAGES CXX)
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
find_package(GTest ${GTEST_EXPECTED_VERSION} EXACT CONFIG REQUIRED)
add_executable(gtest_sample gtest_sample.cc)
target_link_libraries(gtest_sample PRIVATE GTest::gtest_main GTest::gmock)
EOF

    cat > "${WORK_DIR}/gtest_sample.cc" <<'EOF'
#include <gmock/gmock.h>
#include <gtest/gtest.h>

#include <string>
#include <vector>

TEST(SampleTest, Arithmetic) {
  EXPECT_EQ(6 * 7, 42);
  EXPECT_NE(6 * 7, 43);
}

TEST(SampleTest, GmockMatcher) {
  std::vector<std::string> words = {"alpha", "beta", "gamma"};
  EXPECT_THAT(words, ::testing::ElementsAre("alpha", "beta", "gamma"));
  EXPECT_THAT(std::string("openeuler-gtest"), ::testing::HasSubstr("gtest"));
}
EOF

    if output="$(cmake -S "${WORK_DIR}" -B "${WORK_DIR}/build" \
        -DGTEST_EXPECTED_VERSION="${EXPECTED_VERSION}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: cmake configure exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if output="$(cmake --build "${WORK_DIR}/build" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: cmake build exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if output="$("${WORK_DIR}/build/gtest_sample" --gtest_color=no 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: gtest binary exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != *"[  PASSED  ] 2 tests."* ]]; then
        printf 'FAIL: expected 2 passed gtest cases, output was: %s\n' "${output}" >&2
        return 1
    fi
    if [[ "${output}" == *"[  FAILED  ]"* ]]; then
        printf 'FAIL: gtest reported failed tests: %s\n' "${output}" >&2
        return 1
    fi

    printf 'PASS: compiled and ran GTest/GMock test binary (2 tests passed)\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_compile_and_run; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
