#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="bcftools"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local output rc first_line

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

    first_line="${output%%$'\n'*}"
    if [[ "${first_line}" != "bcftools ${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<bcftools %s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${first_line}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${first_line}"
}

test_query_and_bcf_roundtrip() {
    local output rc expected

    WORK_DIR="$(mktemp -d)"
    {
        printf '%s\n' \
            '##fileformat=VCFv4.2' \
            '##contig=<ID=chr1,length=1000>' \
            '##FORMAT=<ID=GT,Number=1,Type=String,Description="Genotype">'
        printf '#CHROM\tPOS\tID\tREF\tALT\tQUAL\tFILTER\tINFO\tFORMAT\tS1\n'
        printf 'chr1\t100\t.\tA\tG\t50\tPASS\t.\tGT\t0/1\n'
        printf 'chr1\t200\t.\tC\tT\t60\tPASS\t.\tGT\t1/1\n'
    } > "${WORK_DIR}/input.vcf"

    expected=$'chr1\t100\tA\tG\nchr1\t200\tC\tT'

    if output="$("${BINARY}" query -f '%CHROM\t%POS\t%REF\t%ALT\n' "${WORK_DIR}/input.vcf" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: bcftools query on VCF exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${expected}" ]]; then
        printf 'FAIL: query result mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${output}" >&2
        return 1
    fi

    if output="$("${BINARY}" view -Ob -o "${WORK_DIR}/out.bcf" "${WORK_DIR}/input.vcf" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: bcftools view -Ob exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -s "${WORK_DIR}/out.bcf" ]]; then
        printf 'FAIL: BCF output file missing or empty: %s\n' \
            "${WORK_DIR}/out.bcf" >&2
        return 1
    fi

    if output="$("${BINARY}" query -f '%CHROM\t%POS\t%REF\t%ALT\n' "${WORK_DIR}/out.bcf" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: bcftools query on BCF exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${expected}" ]]; then
        printf 'FAIL: BCF roundtrip mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${output}" >&2
        return 1
    fi

    printf 'PASS: VCF query and BCF write/read roundtrip\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_query_and_bcf_roundtrip; then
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
