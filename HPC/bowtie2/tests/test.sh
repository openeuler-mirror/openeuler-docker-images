#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BOWTIE2="bowtie2"
BOWTIE2_BUILD="bowtie2-build"
WORK_DIR="$(mktemp -d)"

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local stdout_file stderr_file rc first_line actual_version

    if ! command -v "${BOWTIE2}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${BOWTIE2}" >&2
        return 1
    fi

    stdout_file="${WORK_DIR}/version.out"
    stderr_file="${WORK_DIR}/version.err"

    "${BOWTIE2}" --version >"${stdout_file}" 2>"${stderr_file}"
    rc=$?
    if (( rc != 0 )); then
        printf 'FAIL: bowtie2 --version exited %s: %s\n' \
            "${rc}" "$(cat "${stderr_file}")" >&2
        return 1
    fi

    IFS= read -r first_line < "${stdout_file}" || first_line=""
    if [[ ! "${first_line}" =~ ^.+[[:space:]]version[[:space:]]([0-9]+\.[0-9]+\.[0-9]+)$ ]]; then
        printf 'FAIL: unexpected bowtie2 --version output: %s\n' \
            "${first_line}" >&2
        return 1
    fi
    actual_version="${BASH_REMATCH[1]}"

    if [[ "${actual_version}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${actual_version}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${actual_version}"
}

test_core_function() {
    local output rc suffix found line
    local f_qname f_flag f_rname f_pos f_mapq f_cigar f_rest

    if ! command -v "${BOWTIE2_BUILD}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${BOWTIE2_BUILD}" >&2
        return 1
    fi

    cat > "${WORK_DIR}/ref.fa" <<'EOF'
>chr1
AATAGCGATGTCAACTAACTTGACCGTTGCACAGTATAGAATTATTGAGACTCTTACTCGTGGGCCGCCGTTCCTAGCAAATTCTAGCGATTGGGCATCGAGGAGCGCTTGTTTTTATCAGGAGGCCTACCCCGGGCTTCGGTTAGTGGTCTGTTCCCTCTCGATTACCGCAGCCAGTTTGTGTCTTGACACTTTGCGGCTAGCGGGACCCCTCTGAAATCCATATGACCACGTCGACATCTCGAAAAATTGTTGAGCTGTCCGATCGGGGTTCCACGAGGTTGGGCCGCGGACTAGCCGTTGAGTAATCTGGAACGCATATTGTCCCAGAGTGAAGCCTCTTCTCACGCATCCACGTATACTCAATGGAGAGCGATTGCTGCTGTCGGCGCGAGCGCTTCTAGCTGCTTCAGTGTTTAGACAGCTGAAGCTGCCTGTCATAAAATAATCTTAGGCGGTCACCATACGTTTCATGGCAAAAGGTTCCGTTGAGTATTTCAAGGGGGGCCAAAGTTCTGTCTGTGGTGGCAGGTTATCATCTCCCTTAGGGGCCAACTAAGAGACGAACTCACGTTATGACACCCAGTACCGATACCATAATAATAGGGCGAGCAAGGCACAGGACCCGGTTGGGGTCCTCGCCAACTGCGTAGACGCGTGCCTCACCTGCGAACGGACGCCATTGTGACAAAGCCACGGCAAGCTGGGACATTCCATATCCACTAACGTCTAGCAGTGTCCGCTCCGCGATGGCCATGCTTTCACGTTGGGCGCGAGGATCTAGCGCTTCCTGGGATGGGTGAGGCACATTAGGCGAGCGATGACTTTTCTTCACTATGAGTTCATGGCGTTGAAATAAGAATTACGCCGTCAAGCCACGCAACCGGACAAACAACCCAGCGAGGGGGGCGGATACTAGACCGTATTAGACGTGGACTCATACTGCGGTGGAAGAGCCGCAACATAACGTATCGATTTTTTTGACGAGAGGCGTAAGGAA
EOF

    cat > "${WORK_DIR}/reads.fq" <<'EOF'
@read1
TAGCGGGACCCCTCTGAAATCCATATGACCACGTCGACATCTCGAAAAAT
+
IIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIII
EOF

    output="$("${BOWTIE2_BUILD}" "${WORK_DIR}/ref.fa" "${WORK_DIR}/idx" 2>&1)"
    rc=$?
    if (( rc != 0 )); then
        printf 'FAIL: bowtie2-build exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    for suffix in 1.bt2 2.bt2 3.bt2 4.bt2 rev.1.bt2 rev.2.bt2; do
        if [[ ! -s "${WORK_DIR}/idx.${suffix}" ]]; then
            printf 'FAIL: missing bowtie2 index file: idx.%s\n' "${suffix}" >&2
            return 1
        fi
    done

    output="$("${BOWTIE2}" -x "${WORK_DIR}/idx" -U "${WORK_DIR}/reads.fq" \
        -S "${WORK_DIR}/out.sam" 2>&1)"
    rc=$?
    if (( rc != 0 )); then
        printf 'FAIL: bowtie2 alignment exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -s "${WORK_DIR}/out.sam" ]]; then
        printf 'FAIL: bowtie2 produced no SAM output\n' >&2
        return 1
    fi

    found=0
    f_qname=""
    f_flag=""
    f_rname=""
    f_pos=""
    f_mapq=""
    f_cigar=""
    while IFS=$'\t' read -r f_qname f_flag f_rname f_pos f_mapq f_cigar f_rest; do
        if [[ "${f_qname}" == @* ]]; then
            continue
        fi
        found=1
        break
    done < "${WORK_DIR}/out.sam"

    if (( found == 0 )); then
        printf 'FAIL: no alignment record found in SAM output\n' >&2
        return 1
    fi

    if [[ "${f_qname}" != "read1" || "${f_flag}" != "0" || \
          "${f_rname}" != "chr1" || "${f_pos}" != "201" || \
          "${f_cigar}" != "50M" ]]; then
        printf 'FAIL: unexpected SAM alignment: qname=<%s> flag=<%s> rname=<%s> pos=<%s> mapq=<%s> cigar=<%s>\n' \
            "${f_qname}" "${f_flag}" "${f_rname}" "${f_pos}" "${f_mapq}" "${f_cigar}" >&2
        return 1
    fi

    printf 'PASS: index build and SAM alignment mapped read1 to chr1:201 (50M)\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_core_function; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
