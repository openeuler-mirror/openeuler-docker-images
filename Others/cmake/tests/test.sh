#!/bin/bash
# KunpengTest functional test for CMake (precompiled official binary release).
# The Dockerfile installs the release archive under /usr/local, so `cmake`
# is on PATH at /usr/local/bin/cmake. This test exercises the exact version
# reported by `cmake --version`, real CMake script-mode execution (-P), and
# real `cmake -E` file/hash operations.
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="cmake"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local output rc version_line actual_version expected

    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${BINARY}" >&2
        return 1
    fi

    if output="$("${BINARY}" --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: cmake --version exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    version_line="${output%%$'\n'*}"
    actual_version="${version_line#cmake version }"
    if [ "${actual_version}" = "${EXPECTED_VERSION}" ]; then
        :
    else
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${actual_version}" >&2
        return 1
    fi

    expected="$(printf 'cmake version %s\n\nCMake suite maintained and supported by Kitware (kitware.com/cmake).' "${EXPECTED_VERSION}")"
    if [[ "${output}" != "${expected}" ]]; then
        printf 'FAIL: version output mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact cmake version %s\n' "${EXPECTED_VERSION}"
}

test_script_mode() {
    local script output rc expected="HELLO CMAKE:42"

    if [[ -z "${WORK_DIR}" || ! -d "${WORK_DIR}" ]]; then
        printf 'FAIL: work directory unavailable\n' >&2
        return 1
    fi

    script="${WORK_DIR}/core.cmake"
    cat >"${script}" <<'CMAKESCRIPT'
set(out_file "${CMAKE_CURRENT_LIST_DIR}/result.txt")
file(WRITE "${out_file}" "hello cmake\n")
file(READ "${out_file}" content)
string(TOUPPER "${content}" upper)
string(STRIP "${upper}" stripped)
math(EXPR sum "6 * 7")
message("${stripped}:${sum}")
CMAKESCRIPT

    if output="$("${BINARY}" -P "${script}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: cmake -P exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${expected}" ]]; then
        printf 'FAIL: script result mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${output}" >&2
        return 1
    fi

    if [[ ! -f "${WORK_DIR}/result.txt" ]]; then
        printf 'FAIL: script did not write result.txt\n' >&2
        return 1
    fi

    printf 'PASS: cmake -P script wrote, read, transformed and computed %s\n' "${expected}"
}

test_command_mode() {
    local input output rc expected_hash expected_sha expected_cat

    if [[ -z "${WORK_DIR}" || ! -d "${WORK_DIR}" ]]; then
        printf 'FAIL: work directory unavailable\n' >&2
        return 1
    fi

    input="${WORK_DIR}/input.txt"
    printf 'openeuler-cmake-test\n' >"${input}"
    expected_hash="f13d762785d6316666151ca02eee9ac6c742b0efaccd0fbb73e5abf0092d6d4c"

    if output="$("${BINARY}" -E sha256sum "${input}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: cmake -E sha256sum exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi
    expected_sha="${expected_hash}  ${input}"
    if [[ "${output}" != "${expected_sha}" ]]; then
        printf 'FAIL: sha256 mismatch: expected=<%s> actual=<%s>\n' \
            "${expected_sha}" "${output}" >&2
        return 1
    fi

    if output="$("${BINARY}" -E cat "${input}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: cmake -E cat exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi
    expected_cat="openeuler-cmake-test"
    if [[ "${output}" != "${expected_cat}" ]]; then
        printf 'FAIL: cat mismatch: expected=<%s> actual=<%s>\n' \
            "${expected_cat}" "${output}" >&2
        return 1
    fi

    printf 'PASS: cmake -E sha256sum and cat produced exact results\n'
}

main() {
    local failures=0

    if WORK_DIR="$(mktemp -d)"; then
        :
    else
        printf 'FAIL: could not create temporary work directory\n' >&2
        printf 'TESTS_FAILED: 1 failure(s)\n' >&2
        return 1
    fi

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_script_mode; then
        failures=$((failures + 1))
    fi
    if ! test_command_mode; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
