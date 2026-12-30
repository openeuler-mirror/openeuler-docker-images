#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
        WORK_DIR=""
    fi
}
trap cleanup EXIT

find_bin() {
    local name="$1" p
    if command -v "${name}" >/dev/null 2>&1; then
        command -v "${name}"
        return 0
    fi
    for p in /usr/local/bin/"${name}" /usr/local/sbin/"${name}" \
             /usr/bin/"${name}" /usr/sbin/"${name}" \
             /bin/"${name}" /sbin/"${name}"; do
        if [[ -x "${p}" ]]; then
            printf '%s\n' "${p}"
            return 0
        fi
    done
    return 1
}

test_version() {
    local bin output rc ver

    if ! bin="$(find_bin gzip)"; then
        printf 'FAIL: gzip binary not found\n' >&2
        return 1
    fi

    if output="$("${bin}" --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: gzip --version exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    ver="${output%%$'\n'*}"
    if [[ "${ver}" != "gzip ${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<gzip %s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${ver}" >&2
        return 1
    fi

    printf 'PASS: exact gzip version: %s\n' "${ver}"
}

test_roundtrip() {
    local gzip_bin gunzip_bin output original restored

    if ! gzip_bin="$(find_bin gzip)"; then
        printf 'FAIL: gzip binary not found\n' >&2
        return 1
    fi
    if ! gunzip_bin="$(find_bin gunzip)"; then
        printf 'FAIL: gunzip binary not found\n' >&2
        return 1
    fi

    WORK_DIR="$(mktemp -d)"
    printf 'hello gzip %s\n' "${EXPECTED_VERSION}" > "${WORK_DIR}/expected.txt"
    original="$(<"${WORK_DIR}/expected.txt")"

    if ! output="$("${gzip_bin}" -c "${WORK_DIR}/expected.txt" | "${gzip_bin}" -t 2>&1)"; then
        printf 'FAIL: gzip -t rejected compressed stream: %s\n' "${output}" >&2
        return 1
    fi

    if ! output="$("${gzip_bin}" -c "${WORK_DIR}/expected.txt" | "${gunzip_bin}" -c 2>&1)"; then
        printf 'FAIL: gunzip -c failed on compressed stream: %s\n' "${output}" >&2
        return 1
    fi
    if [[ "${output}" != "${original}" ]]; then
        printf 'FAIL: pipe roundtrip mismatch: expected=<%s> actual=<%s>\n' \
            "${original}" "${output}" >&2
        return 1
    fi

    if ! "${gzip_bin}" "${WORK_DIR}/expected.txt"; then
        printf 'FAIL: gzip file compression failed\n' >&2
        return 1
    fi
    if [[ ! -f "${WORK_DIR}/expected.txt.gz" ]]; then
        printf 'FAIL: gzip did not create .gz output\n' >&2
        return 1
    fi
    if ! "${gunzip_bin}" "${WORK_DIR}/expected.txt.gz"; then
        printf 'FAIL: gunzip file decompression failed\n' >&2
        return 1
    fi
    if [[ ! -f "${WORK_DIR}/expected.txt" ]]; then
        printf 'FAIL: gunzip did not restore original file name\n' >&2
        return 1
    fi
    restored="$(<"${WORK_DIR}/expected.txt")"
    if [[ "${restored}" != "${original}" ]]; then
        printf 'FAIL: decompressed file differs: expected=<%s> actual=<%s>\n' \
            "${original}" "${restored}" >&2
        return 1
    fi

    printf 'PASS: gzip roundtrip compression and decompression\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_roundtrip; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
