#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="cutadapt"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local output rc

    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${BINARY}" >&2
        return 1
    fi

    if output="$("${BINARY}" --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: version command exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${output}"
}

test_adapter_trimming() {
    local input_file output_file trim_out rc actual expected

    WORK_DIR="$(mktemp -d)"
    input_file="${WORK_DIR}/input.fastq"
    output_file="${WORK_DIR}/trimmed.fastq"

    printf '@read1\nACGTACGTAGATCGGAAGAGC\n+\nIIIIIIIIIIIIIIIIIIIII\n' > "${input_file}"

    if trim_out="$("${BINARY}" -a AGATCGGAAGAGC -o "${output_file}" "${input_file}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: adapter trimming exited %s: %s\n' "${rc}" "${trim_out}" >&2
        return 1
    fi

    if [[ ! -s "${output_file}" ]]; then
        printf 'FAIL: trimmed output file missing or empty: %s\n' "${output_file}" >&2
        return 1
    fi

    expected=$(printf '@read1\nACGTACGT\n+\nIIIIIIII\n')
    actual="$(< "${output_file}")"
    if [[ "${actual}" != "${expected}" ]]; then
        printf 'FAIL: trimmed read mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${actual}" >&2
        return 1
    fi

    printf 'PASS: 3-prime adapter trimmed, output read is ACGTACGT\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_adapter_trimming; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
