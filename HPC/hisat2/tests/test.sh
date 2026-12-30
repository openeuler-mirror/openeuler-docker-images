#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="hisat2"
BUILD_BINARY="hisat2-build"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local output rc first_line actual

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

    first_line="${output%%$'\n'*}"
    if [[ "${first_line}" =~ ^[^[:space:]]+[[:space:]]version[[:space:]]([^[:space:]]+)$ ]]; then
        actual="${BASH_REMATCH[1]}"
    else
        printf 'FAIL: unexpected version output: %s\n' "${first_line}" >&2
        return 1
    fi

    if [[ "${actual}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${actual}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${actual}"
}

test_index_and_align() {
    local ref_fa reads_fq index_base sam_out output rc
    local record line qname flag rname pos mapq cigar field_count
    local -a fields

    if ! command -v "${BUILD_BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${BUILD_BINARY}" >&2
        return 1
    fi

    WORK_DIR="$(mktemp -d)"
    ref_fa="${WORK_DIR}/ref.fa"
    reads_fq="${WORK_DIR}/reads.fq"
    index_base="${WORK_DIR}/idx"
    sam_out="${WORK_DIR}/out.sam"

    cat > "${ref_fa}" <<'EOF'
>chr1
AAGCCCAATAAACCACTCTGACTGGCCGAATAGGGATATAGGCAACGACATGTGCGGCGA
CCCTTGCGACAGTGACGCTTTCGCCGTTGCCTAAACCTATTTGAAGGAGTCTAGCAGCCG
CAGTAAGGCACAATACCTCGTCCGTGTTACCAGACCAAACAAGACGTCCTCTTCAATGTT
TAAATGACCCTCTCGTCATAAAACCTTTCTACTATGTGTTCCGCAAGAATCAACAACTAC
AATGGCGCGTCGTGAATAACGCGACGGCTGAGACGAACGGCGCGTGAATGAAGCGCTTAA
ACAGCTCAGGAGCCAGTCCCCTACGTCGCATATCCTGGCCACTGGAGGTGAAGCGAATGG
TATCGATACGTAGGAGGTGTGCCTTCGTAGGCTGTTTCTCAGGACGCCCAACTATTCTTT
CCAATCCTACATCTGTTTCTTGCGTCGTAGCGGGACCCTCCATTGTTACTTATTAGGTTC
TCGTTATGTCTCATAATCTCAGTGCTGGTGTGATAAGCAAACCACCCTACTGGCACGAAG
TTCACAGAAGTGAGATTATGTCTCGTTTGGCAGTCTTGATGCTCGGGGGACACTTCTTTA
EOF

    cat > "${reads_fq}" <<'EOF'
@read1
AAGCCCAATAAACCACTCTGACTGGCCGAATAGGGATATAGGCAACGACATGTGCGGCGACCCTTGCGACAGTGACGCTTTCGCCGTTGCCTAAACCTAT
+
IIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIII
EOF

    if output="$("${BUILD_BINARY}" "${ref_fa}" "${index_base}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: hisat2-build exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -f "${index_base}.1.ht2" ]]; then
        printf 'FAIL: index file missing: %s.1.ht2\n' "${index_base}" >&2
        return 1
    fi

    if output="$("${BINARY}" -x "${index_base}" -U "${reads_fq}" \
        --no-spliced-alignment -S "${sam_out}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: hisat2 alignment exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -s "${sam_out}" ]]; then
        printf 'FAIL: SAM output missing or empty: %s\n' "${sam_out}" >&2
        return 1
    fi

    record=""
    while IFS= read -r line; do
        if [[ "${line}" == @* ]]; then
            continue
        fi
        record="${line}"
        break
    done < "${sam_out}"

    if [[ -z "${record}" ]]; then
        printf 'FAIL: no alignment record in SAM output\n' >&2
        return 1
    fi

    IFS=$'\t' read -r -a fields <<< "${record}"
    field_count="${#fields[@]}"
    if (( field_count < 11 )); then
        printf 'FAIL: SAM record has %s fields: %s\n' "${field_count}" "${record}" >&2
        return 1
    fi

    qname="${fields[0]}"
    flag="${fields[1]}"
    rname="${fields[2]}"
    pos="${fields[3]}"
    mapq="${fields[4]}"
    cigar="${fields[5]}"

    if [[ "${qname}" != "read1" ]]; then
        printf 'FAIL: unexpected read name: <%s>\n' "${qname}" >&2
        return 1
    fi
    if [[ "${flag}" != "0" || "${rname}" != "chr1" || "${pos}" != "1" || "${cigar}" != "100M" ]]; then
        printf 'FAIL: unexpected alignment: flag=<%s> rname=<%s> pos=<%s> mapq=<%s> cigar=<%s>\n' \
            "${flag}" "${rname}" "${pos}" "${mapq}" "${cigar}" >&2
        return 1
    fi
    if [[ "${record}" != *$'\tNM:i:0'* ]]; then
        printf 'FAIL: expected exact match NM:i:0 in SAM record: %s\n' "${record}" >&2
        return 1
    fi

    printf 'PASS: index built and read aligned exactly once (100M at chr1:1)\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_index_and_align; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
