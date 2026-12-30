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

test_canu_version() {
    local output rc

    if output="$(canu -version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: canu -version exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "canu ${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<canu %s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact canu version: %s\n' "${output}"
}

test_store_roundtrip() {
    local seq_a seq_b output rc records

    seq_a="$(printf 'ACGT%.0s' {1..30})"
    seq_b="$(printf 'TTGGCA%.0s' {1..15})"

    {
        printf '>readA\n%s\n' "${seq_a}"
        printf '>readB\n%s\n' "${seq_b}"
    } > "${WORK_DIR}/input.fa"

    if output="$(sqStoreCreate -o "${WORK_DIR}/reads.seqStore" \
            -pacbio testlib "${WORK_DIR}/input.fa" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: sqStoreCreate exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if output="$(sqStoreDumpFASTQ -S "${WORK_DIR}/reads.seqStore" \
            -o - -raw 2>"${WORK_DIR}/dump.err")"; then
        :
    else
        rc=$?
        printf 'FAIL: sqStoreDumpFASTQ exited %s: %s\n' \
            "${rc}" "$(cat "${WORK_DIR}/dump.err" 2>/dev/null)" >&2
        return 1
    fi

    printf '%s\n' "${output}" > "${WORK_DIR}/dumped.fq"

    records="$(grep -c '^@' "${WORK_DIR}/dumped.fq")"
    if [[ "${records}" != "2" ]]; then
        printf 'FAIL: expected 2 dumped reads, got %s\n' "${records}" >&2
        return 1
    fi

    if ! grep -Fqx -- "${seq_a}" "${WORK_DIR}/dumped.fq"; then
        printf 'FAIL: dumped reads are missing the first stored read sequence\n' >&2
        return 1
    fi

    if ! grep -Fqx -- "${seq_b}" "${WORK_DIR}/dumped.fq"; then
        printf 'FAIL: dumped reads are missing the second stored read sequence\n' >&2
        return 1
    fi

    printf 'PASS: canu read store roundtrip preserved 2 reads and their sequences\n'
}

main() {
    local failures=0

    WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/canu-test.XXXXXX")"

    if ! test_canu_version; then
        failures=$((failures + 1))
    fi
    if ! test_store_roundtrip; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
    return 0
}

main "$@"
