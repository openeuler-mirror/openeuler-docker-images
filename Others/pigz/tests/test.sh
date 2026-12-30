#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"
BINARY="pigz"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local output rc actual expected

    expected="pigz ${EXPECTED_VERSION}"

    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${BINARY}" >&2
        return 1
    fi

    if output="$("${BINARY}" --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: version command exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    actual="${output#pigz }"
    if [ "${actual}" != "${EXPECTED_VERSION}" ] || [ "${output}" != "${expected}" ]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${output}"
}

test_compress_decompress() {
    local output rc content_file gz_file restored_file restored_unpigz i

    WORK_DIR="$(mktemp -d)" || {
        printf 'FAIL: mktemp failed\n' >&2
        return 1
    }

    content_file="${WORK_DIR}/sample.txt"
    gz_file="${content_file}.gz"
    restored_file="${WORK_DIR}/restored.txt"
    restored_unpigz="${WORK_DIR}/restored_unpigz.txt"

    : > "${content_file}" || {
        printf 'FAIL: could not create test input\n' >&2
        return 1
    }
    for i in {1..2000}; do
        printf 'pigz roundtrip line %05d: parallel gzip compression test data\n' "${i}" >> "${content_file}"
    done

    if output="$("${BINARY}" -k -p 2 "${content_file}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: compression exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -f "${gz_file}" ]]; then
        printf 'FAIL: compressed file not created: %s\n' "${gz_file}" >&2
        return 1
    fi
    if [[ ! -f "${content_file}" ]]; then
        printf 'FAIL: original file removed despite -k\n' >&2
        return 1
    fi

    if output="$("${BINARY}" -dc "${gz_file}" 2>&1 > "${restored_file}")"; then
        :
    else
        rc=$?
        printf 'FAIL: decompression exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "$(sha256sum "${content_file}" | cut -d' ' -f1)" != "$(sha256sum "${restored_file}" | cut -d' ' -f1)" ]]; then
        printf 'FAIL: pigz decompressed content differs from original\n' >&2
        return 1
    fi

    if ! command -v unpigz >/dev/null 2>&1; then
        printf 'FAIL: binary not found: unpigz\n' >&2
        return 1
    fi

    if output="$(unpigz -c "${gz_file}" 2>&1 > "${restored_unpigz}")"; then
        :
    else
        rc=$?
        printf 'FAIL: unpigz exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "$(sha256sum "${content_file}" | cut -d' ' -f1)" != "$(sha256sum "${restored_unpigz}" | cut -d' ' -f1)" ]]; then
        printf 'FAIL: unpigz decompressed content differs from original\n' >&2
        return 1
    fi

    printf 'PASS: compress and decompress roundtrip with pigz and unpigz\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_compress_decompress; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
