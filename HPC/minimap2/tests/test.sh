#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="minimap2"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local output rc release

    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${BINARY}" >&2
        return 1
    fi

    output="$("${BINARY}" --version 2>&1)"
    rc=$?
    if [[ "${rc}" -ne 0 ]]; then
        printf 'FAIL: version command exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" =~ ^([0-9]+(\.[0-9]+)+)(-r[0-9]+)?$ ]]; then
        release="${BASH_REMATCH[1]}"
    else
        printf 'FAIL: unexpected version output format: <%s>\n' "${output}" >&2
        return 1
    fi

    if [[ "${release}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${output}"
}

write_fixtures() {
    local dir="$1"

    mkdir -p "${dir}" || return 1
    cat > "${dir}/ref.fa" <<'FASTA'
>ref1
GAATGCCGCAACGCAGTAGATAGCAGCGGGTGCTTAGACAGGATTGCGCGAATACTAGTACATATACCCACCACCCATATGCGTAAACTGAGCACGGACTGATTTCGGAGTCCAGTCATCTCCGACCCAAAGACTTGTGCCATTCAGGAAGCAGGTAACCCCTACGAATGGGGTAAACCTGGCTTGCAAGCTTTGTTACG
FASTA
    cat > "${dir}/query.fa" <<'FASTA'
>query1
ACGCAGTAGATAGCAGCGGGTGCTTAGACAGGATTGCGCGAATACTAGTACATATACCCACCACCCATATGCGTAAACTGAGCACGGACTGATTTCGGAGTCCAGTCATCTCCGACCCAA
FASTA
}

check_sam() {
    local sam="$1"
    local dir="$2"

    if ! grep -q $'^@SQ\tSN:ref1\tLN:200$' "${sam}"; then
        printf 'FAIL: SAM header missing @SQ SN:ref1 LN:200\n' >&2
        return 1
    fi

    if ! grep -Eq $'^query1\t0\tref1\t11\t[0-9]+\t120M\t' "${sam}"; then
        printf 'FAIL: SAM missing exact 120M alignment of query1 at ref1:11\n' >&2
        printf 'SAM head:\n' >&2
        head -n 10 "${sam}" >&2
        return 1
    fi
    return 0
}

test_direct_sam_alignment() {
    local dir="${WORK_DIR}/direct"
    local output rc

    write_fixtures "${dir}" || {
        printf 'FAIL: could not create test fixtures\n' >&2
        return 1
    }

    "${BINARY}" -a "${dir}/ref.fa" "${dir}/query.fa" > "${dir}/aln.sam" 2> "${dir}/aln.err"
    rc=$?
    if [[ "${rc}" -ne 0 ]]; then
        printf 'FAIL: minimap2 direct alignment exited %s\n' "${rc}" >&2
        head -n 10 "${dir}/aln.err" >&2
        return 1
    fi

    if ! check_sam "${dir}/aln.sam" "${dir}"; then
        return 1
    fi

    output="$(grep -Ec $'^query1\t0\tref1\t11\t[0-9]+\t120M\t' "${dir}/aln.sam")"
    printf 'PASS: direct SAM alignment produced %s primary alignment record(s)\n' "${output}"
}

test_index_then_sam_alignment() {
    local dir="${WORK_DIR}/indexed"
    local rc

    write_fixtures "${dir}" || {
        printf 'FAIL: could not create test fixtures\n' >&2
        return 1
    }

    "${BINARY}" -d "${dir}/ref.mmi" "${dir}/ref.fa" > "${dir}/index.out" 2> "${dir}/index.err"
    rc=$?
    if [[ "${rc}" -ne 0 ]]; then
        printf 'FAIL: minimap2 index build exited %s\n' "${rc}" >&2
        head -n 10 "${dir}/index.err" >&2
        return 1
    fi

    if [[ ! -s "${dir}/ref.mmi" ]]; then
        printf 'FAIL: minimap2 did not create a non-empty index file\n' >&2
        return 1
    fi

    "${BINARY}" -a "${dir}/ref.mmi" "${dir}/query.fa" > "${dir}/aln.sam" 2> "${dir}/aln.err"
    rc=$?
    if [[ "${rc}" -ne 0 ]]; then
        printf 'FAIL: minimap2 alignment with index exited %s\n' "${rc}" >&2
        head -n 10 "${dir}/aln.err" >&2
        return 1
    fi

    if ! check_sam "${dir}/aln.sam" "${dir}"; then
        return 1
    fi

    printf 'PASS: index build and SAM alignment from saved index succeeded\n'
}

main() {
    local failures=0

    WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/minimap2-test.XXXXXX")"
    if [[ -z "${WORK_DIR}" || ! -d "${WORK_DIR}" ]]; then
        printf 'FAIL: could not create temporary directory\n' >&2
        return 1
    fi

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_direct_sam_alignment; then
        failures=$((failures + 1))
    fi
    if ! test_index_then_sam_alignment; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
