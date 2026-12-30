#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="bamtools"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

# Minimal coordinate-sorted BAM (BGZF) with header chr1/1000 and two 10M reads.
BAM_B64="H4sIBAAAAAAA/wYAQkMCAJIAc3L0ZdRlYGBw8HDhDPOzMtQz4wz2t0rOzy9KycxLLEnlcggO5Az2s0rOKDLk9AEqMDAw4GIEamAFYpAgwwtmBgZLBgjgBGI2G08hkAIuIP4PBSC5otTEFEOGBUCWkAcQasABTLMwAc1GYM0dHS4uSgjNAJi/CMPAAAAAH4sIBAAAAAAA/wYAQkMCABsAAwAAAAAAAAAAAA=="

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

    version_line="$(printf '%s\n' "${output}" | grep -m1 '^bamtools ')"
    if [[ -z "${version_line}" ]]; then
        printf 'FAIL: no bamtools version line in output: %s\n' "${output}" >&2
        return 1
    fi
    actual="${version_line#bamtools }"
    if [[ "${actual}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${actual}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${actual}"
}

make_bam() {
    local bam="$1"
    if ! printf '%s' "${BAM_B64}" | base64 -d > "${bam}"; then
        printf 'FAIL: could not decode embedded BAM fixture\n' >&2
        return 1
    fi
    if [[ ! -s "${bam}" ]]; then
        printf 'FAIL: decoded BAM fixture is empty\n' >&2
        return 1
    fi
    return 0
}

test_count() {
    local output rc

    if output="$("${BINARY}" count -in "${WORK_DIR}/test.bam" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: count command exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "2" ]]; then
        printf 'FAIL: count mismatch: expected=<2> actual=<%s>\n' "${output}" >&2
        return 1
    fi

    printf 'PASS: count reports 2 alignments\n'
}

test_convert_sam() {
    local sam="${WORK_DIR}/out.sam" rc output

    if output="$("${BINARY}" convert -format sam -in "${WORK_DIR}/test.bam" -out "${sam}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: convert command exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if ! grep -Fq $'@SQ\tSN:chr1\tLN:1000' "${sam}"; then
        printf 'FAIL: converted SAM missing @SQ header for chr1/1000\n' >&2
        return 1
    fi
    if ! grep -Fqx $'read1\t0\tchr1\t10\t60\t10M\t*\t0\t0\tACGTACGTAC\tIIIIIIIIII' "${sam}"; then
        printf 'FAIL: converted SAM missing read1 record\n' >&2
        return 1
    fi
    if ! grep -Fqx $'read2\t0\tchr1\t20\t60\t10M\t*\t0\t0\tTTTTGGGGCC\tIIIIIIIIII' "${sam}"; then
        printf 'FAIL: converted SAM missing read2 record\n' >&2
        return 1
    fi

    printf 'PASS: convert BAM to SAM preserves records\n'
}

test_index() {
    local bai="${WORK_DIR}/test.bam.bai" rc output

    if output="$("${BINARY}" index -in "${WORK_DIR}/test.bam" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: index command exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -s "${bai}" ]]; then
        printf 'FAIL: index file not created or empty: %s\n' "${bai}" >&2
        return 1
    fi

    printf 'PASS: index creates non-empty BAI file\n'
}

test_stats() {
    local output rc

    if output="$("${BINARY}" stats -in "${WORK_DIR}/test.bam" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: stats command exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if ! printf '%s\n' "${output}" | grep -Eq '^Total reads:[[:space:]]+2$'; then
        printf 'FAIL: stats total reads mismatch: %s\n' "${output}" >&2
        return 1
    fi
    if ! printf '%s\n' "${output}" | grep -Eq '^Mapped reads:[[:space:]]+2'; then
        printf 'FAIL: stats mapped reads mismatch: %s\n' "${output}" >&2
        return 1
    fi

    printf 'PASS: stats reports 2 total and 2 mapped reads\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi

    WORK_DIR="$(mktemp -d)"

    if ! make_bam "${WORK_DIR}/test.bam"; then
        failures=$((failures + 1))
    else
        if ! test_count; then
            failures=$((failures + 1))
        fi
        if ! test_convert_sam; then
            failures=$((failures + 1))
        fi
        if ! test_index; then
            failures=$((failures + 1))
        fi
        if ! test_stats; then
            failures=$((failures + 1))
        fi
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
