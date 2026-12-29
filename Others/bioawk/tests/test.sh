#!/bin/bash
# KunpengTest: version-evidence=upstream
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="bioawk"
UPSTREAM_AWK_VERSION="awk version 20110810"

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
        printf 'FAIL: %s --version exited %s: %s\n' \
            "${BINARY}" "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${UPSTREAM_AWK_VERSION}" ]]; then
        printf 'FAIL: version output mismatch: expected=<%s> actual=<%s>\n' \
            "${UPSTREAM_AWK_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact upstream version output: %s\n' "${output}"
}

test_fastx_revcomp() {
    local output rc expected

    expected="$(printf '>s1\nCGTT')"
    if output="$(printf '>s1\nAACG\n' | "${BINARY}" -c fastx '{print ">"$name;print revcomp($seq)}' 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: bioawk fastx revcomp exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${expected}" ]]; then
        printf 'FAIL: fastx revcomp mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${output}" >&2
        return 1
    fi

    printf 'PASS: bioawk -c fastx parses FASTA and revcomp returns expected sequence\n'
}

test_awk_compatibility() {
    local output rc

    if output="$(printf '1 2\n3 4\n' | "${BINARY}" '{sum += $1 + $2} END {print sum}' 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: bioawk awk expression exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "10" ]]; then
        printf 'FAIL: awk expression mismatch: expected=<10> actual=<%s>\n' \
            "${output}" >&2
        return 1
    fi

    printf 'PASS: bioawk evaluates standard AWK arithmetic and END block\n'
}

test_sam_flag_filter() {
    local input output rc expected

    input="$(printf 'r1\t4\tchr1\t100\t60\t4M\t*\t0\t0\tACGT\tIIII\nr2\t0\tchr1\t200\t60\t4M\t*\t0\t0\tTGCA\tIIII')"
    expected="$(printf 'r1\t4\tchr1\t100\t60\t4M\t*\t0\t0\tACGT\tIIII')"

    if output="$(printf '%s\n' "${input}" | "${BINARY}" -c sam 'and($flag,4)' 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: bioawk sam filter exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${expected}" ]]; then
        printf 'FAIL: sam unmapped filter mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${output}" >&2
        return 1
    fi

    printf 'PASS: bioawk -c sam and($flag,4) selects unmapped SAM record\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_fastx_revcomp; then
        failures=$((failures + 1))
    fi
    if ! test_awk_compatibility; then
        failures=$((failures + 1))
    fi
    if ! test_sam_flag_filter; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
