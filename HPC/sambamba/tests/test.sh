#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="sambamba"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local output rc version_line actual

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

    version_line="$(printf '%s\n' "${output}" | grep -m1 '^sambamba ')"
    if [[ -z "${version_line}" ]]; then
        printf 'FAIL: no sambamba version line in output: %s\n' "${output}" >&2
        return 1
    fi
    actual="${version_line#sambamba }"
    actual="${actual%% *}"
    if [[ "${actual}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${actual}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${actual}"
}

make_sam() {
    local sam="$1"
    printf '%s\n' \
        $'@HD\tVN:1.6\tSO:coordinate' \
        $'@SQ\tSN:chr1\tLN:1000' \
        $'read1\t0\tchr1\t10\t60\t4M\t*\t0\t0\tACGT\tIIII' \
        $'read2\t0\tchr1\t20\t60\t4M\t*\t0\t0\tTGCA\tIIII' > "${sam}"
}

test_view_count() {
    local output rc

    if output="$("${BINARY}" -q view -c -S "${WORK_DIR}/test.sam" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: view count exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "2" ]]; then
        printf 'FAIL: view count mismatch: expected=<2> actual=<%s>\n' "${output}" >&2
        return 1
    fi

    printf 'PASS: view counts 2 alignments\n'
}

test_sam_to_bam() {
    local bam="${WORK_DIR}/test.bam" rc output

    if output="$("${BINARY}" -q view -S -f bam -o "${bam}" "${WORK_DIR}/test.sam" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: sam to bam exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -s "${bam}" ]]; then
        printf 'FAIL: BAM output not created or empty: %s\n' "${bam}" >&2
        return 1
    fi

    if ! output="$("${BINARY}" -q view -c "${bam}" 2>&1)"; then
        printf 'FAIL: count on BAM failed: %s\n' "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "2" ]]; then
        printf 'FAIL: BAM read count mismatch: expected=<2> actual=<%s>\n' "${output}" >&2
        return 1
    fi

    printf 'PASS: sam to bam conversion preserves alignments\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi

    WORK_DIR="$(mktemp -d)"
    make_sam "${WORK_DIR}/test.sam"

    if ! test_view_count; then
        failures=$((failures + 1))
    fi
    if ! test_sam_to_bam; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
