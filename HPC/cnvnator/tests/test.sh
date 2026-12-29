#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="cnvnator"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_binary() {
    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${BINARY}" >&2
        return 1
    fi
    printf 'PASS: binary available on PATH: %s\n' "${BINARY}"
}

test_version() {
    local output rc version_line

    output="$("${BINARY}" 2>&1)"
    rc=$?
    if [[ "${rc}" -ne 0 ]]; then
        printf 'FAIL: version/usage invocation exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    version_line="$(printf '%s\n' "${output}" | grep -m1 '^CNVnator ')"
    if [[ "${version_line}" != "CNVnator v${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "CNVnator v${EXPECTED_VERSION}" "${version_line:-<missing>}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${version_line}"
}

test_tree_extraction() {
    local output rc

    WORK_DIR="$(mktemp -d)"

    printf '@HD\tVN:1.6\tSO:coordinate\n@SQ\tSN:chr1\tLN:1000\n' > "${WORK_DIR}/test.sam"
    printf 'r1\t0\tchr1\t101\t60\t50M\t*\t0\t0\tACGTACGTACGTACGTACGTACGTACGTACGTACGTACGTACGTACGTAC\tIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIII\n' >> "${WORK_DIR}/test.sam"

    output="$("${BINARY}" -root "${WORK_DIR}/test.root" -tree "${WORK_DIR}/test.sam" -chrom chr1 2>&1)"
    rc=$?
    if [[ "${rc}" -ne 0 ]]; then
        printf 'FAIL: -tree exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi
    if ! printf '%s\n' "${output}" | grep -q 'Total of 1 reads were placed\.'; then
        printf 'FAIL: -tree did not place expected read: %s\n' "${output}" >&2
        return 1
    fi
    if [[ ! -s "${WORK_DIR}/test.root" ]]; then
        printf 'FAIL: ROOT output file was not created\n' >&2
        return 1
    fi

    output="$("${BINARY}" -root "${WORK_DIR}/test.root" -ls 2>&1)"
    rc=$?
    if [[ "${rc}" -ne 0 ]]; then
        printf 'FAIL: -ls exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi
    if ! printf '%s\n' "${output}" | grep -q '^Root file: '; then
        printf 'FAIL: -ls did not report root file: %s\n' "${output}" >&2
        return 1
    fi
    if ! printf '%s\n' "${output}" | grep -q '^RD TREES: chr1$'; then
        printf 'FAIL: -ls did not list chr1 RD tree: %s\n' "${output}" >&2
        return 1
    fi

    printf 'PASS: extracted mapped read into ROOT tree and read it back\n'
}

main() {
    local failures=0

    if ! test_binary; then
        failures=$((failures + 1))
    fi
    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_tree_extraction; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
