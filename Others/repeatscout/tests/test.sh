#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

REPEATSCOUT="RepeatScout"
BUILD_LMER="build_lmer_table"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

ensure_work_dir() {
    if [[ -z "${WORK_DIR}" || ! -d "${WORK_DIR}" ]]; then
        WORK_DIR="$(mktemp -d)" || {
            printf 'FAIL: unable to create temporary directory\n' >&2
            return 1
        }
    fi
    return 0
}

test_version_repeatscout() {
    local output rc first_line reported

    if ! command -v "${REPEATSCOUT}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${REPEATSCOUT}" >&2
        return 1
    fi

    if output="$("${REPEATSCOUT}" --h 2>&1)"; then
        rc=0
    else
        rc=$?
    fi

    if [[ "${rc}" -ne 1 ]]; then
        printf 'FAIL: %s --h exited %s, expected usage exit status 1: %s\n' \
            "${REPEATSCOUT}" "${rc}" "${output}" >&2
        return 1
    fi

    first_line="${output%%$'\n'*}"
    reported="${first_line#RepeatScout Version }"
    if [[ "${reported}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch for %s: expected=<%s> actual=<%s>\n' \
            "${REPEATSCOUT}" "${EXPECTED_VERSION}" "${reported}" >&2
        return 1
    fi
    if [[ "${first_line}" != "RepeatScout Version ${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: unexpected version line for %s: <%s>\n' \
            "${REPEATSCOUT}" "${first_line}" >&2
        return 1
    fi

    printf 'PASS: %s exact version: %s\n' "${REPEATSCOUT}" "${reported}"
}

test_version_build_lmer_table() {
    local output rc first_line reported

    if ! command -v "${BUILD_LMER}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${BUILD_LMER}" >&2
        return 1
    fi

    if output="$("${BUILD_LMER}" --h 2>&1)"; then
        rc=0
    else
        rc=$?
    fi

    if [[ "${rc}" -ne 1 ]]; then
        printf 'FAIL: %s --h exited %s, expected usage exit status 1: %s\n' \
            "${BUILD_LMER}" "${rc}" "${output}" >&2
        return 1
    fi

    first_line="${output%%$'\n'*}"
    reported="${first_line#build_lmer_table Version }"
    if [[ "${reported}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch for %s: expected=<%s> actual=<%s>\n' \
            "${BUILD_LMER}" "${EXPECTED_VERSION}" "${reported}" >&2
        return 1
    fi
    if [[ "${first_line}" != "build_lmer_table Version ${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: unexpected version line for %s: <%s>\n' \
            "${BUILD_LMER}" "${first_line}" >&2
        return 1
    fi

    printf 'PASS: %s exact version: %s\n' "${BUILD_LMER}" "${reported}"
}

test_core_repeatscout_pipeline() {
    local fasta freq out output rc line
    local expected_consensus="AAGCCCAATAAACCACTCTGACTGGCCGAATAGGGATATAGGCAACGACATGTGCGGCGACCCTTGCGACAGTGACGCTTTCGCCGTTGCCTAAACCTATTTGAAGGAGTCTAGCAGCCG"
    local expected_lmer="AATAAAC"

    if ! ensure_work_dir; then
        return 1
    fi
    fasta="${WORK_DIR}/input.fa"
    freq="${WORK_DIR}/input.freq"
    out="${WORK_DIR}/input.out"

    cat > "${fasta}" <<'EOF'
>synthetic_repeat_test
CAGTAAGGCACAATACCTCGTCCGTGTTACCAGACCAAACAAGACGTCCTCTTCAATGTTTAAATGACCC
TCTCGTCATAAAACCTTTCTACTATGTGTTCCGCAAGAATCAACAACTACAATGGCGCGTCGTGAATAAC
GCGACGGCTGAGACGAACGGCGCGTGAATGAAGCGCTTAAACAGCTCAGGAGCCAGTCCCCTACGTCGCA
TATCCTGGCCACTGGAGGTGAAGCGAATGGTATCGATACGTAGGAGGTGTGCCTTCGTAGGCTGTTTCTC
AGGACGCCCAACTATTCTTTCCAATCCTACATCTGTTTCTTGCGTCGTAGCGGGACCCTCCATTGTTACT
TATTAGGTTCTCGTTATGTCTCATAATCTCAGTGCTGGTGTGATAAGCAAACCACCCTACTGGCACGAAG
TTCACAGAAGTGAGATTATGTCTCGTTTGGCAGTCTTGATGCTCGGGGGACACTTCTTTAAGCTCGGTGT
GGTGGGCACGACCCTGGACGCGCGACGAAGCTAAGTTTGCAGTAATTAACCGACATCTTTGTGAACCGAC
CCACATTTGACGGTACGCTACCGCAACGGTATGTGTTAATAAGCCCAATAAACCACTCTGACTGGCCGAA
TAGGGATATAGGCAACGACATGTGCGGCGACCCTTGCGACAGTGACGCTTTCGCCGTTGCCTAAACCTAT
TTGAAGGAGTCTAGCAGCCGGGAACAGACTTGCTTATGTGGACGTTGTATAGGGATATTACGTTACGCGT
TAACCGATACATACTGGTTTCTCTCCAGTGGAGGTCTTGGTTGCCTCTAGTTTCTACGATATACTCATGG
TAGTGTAACGCATAATCGAAGAGGGTCCTCCCATCTCCTGTGATGCATGGTGTGCTTACTGGGATGAATG
CGCCGCAAGTAGCAGGTCCCGGCGTGGATACCTGATAGATGGTGACTAGCATGTACAAGTAACCTTGTCT
ATTGAGCTTCGAGGATGCATACAAGCCCACCCGCAGCCGCAACAGCGACGACTAATTGATCAGTAATTTA
TTAAGCACGGTGTTAACTTCTGTTTAGTGGGCTAAAATAGCAGATGTAGGGACCTCAGGAGCTAGACGGG
GACCTACAACTTTGCGGGAACCAAGTTTTTGCAGTAGTGACTAACGCCGGGAATTCCTCGATATATAGTT
TGATAGCTGATACTTATGGCGCAACGGCCACGCCCACTTTGGCTATTGGAGAGTTAAGGAATTATCGTCA
TAGACACTTCGGGTTGAGAGATGGCGACGGTCAGTGCATGAGGCCGTCCCCAGAAGCTCCAAGCCCAATA
AACCACTCTGACTGGCCGAATAGGGATATAGGCAACGACATGTGCGGCGACCCTTGCGACAGTGACGCTT
TCGCCGTTGCCTAAACCTATTTGAAGGAGTCTAGCAGCCGCCTATGCTGTCCGTCGTTGTTCCCGATGAA
GACGTCTACTGATATGCTAGCAGAGCCAGTCTTAAAGCCTAGCGAACTTAATACCGTAGCTCAGAATTAT
GGAGAGCAGCAGGCTTCCATAGCACAGGTTGACGGAGGAGTTTTGCTTGGATATCGGAAGGGTTCTGTAG
TGAATGCACTACACGGTACTGGTACGTGGCAACTTAGGTCGTCACATCTAGGAGGCCGCACCCTAGGTCA
AGTTTTACGATTGCCCTAACGCCGCGGAGCGCGACCCGAAAAGCTATGGTCTGTAACTTTTCGCGGGTCG
AGCTAGTCCAAGTTCCGGCCTTTGTAATTCCGAAGTTGAATCGGTGATACGGATTGACATGGGCCTAAAC
GTTCCGGCTGGTGTAGGATGATGCATCTCCAACATGTCTCTTACCGTTGCTGGGTCCGGCGGCTGTGGGA
TTGCGAGAGTGTCCGGCACCACCAATGTACACTTTCGGGAACACTCATTCGAAGAGGTTCTGCAGCTGCA
GGCCTTGATACCTGCAGTCTGGGAGGCAATGCTGAGGCCCTCTGTTCCATGAAACCCGTACTATATCTTA
TGATGACAATAAGCCCAATAAACCACTCTGACTGGCCGAATAGGGATATAGGCAACGACATGTGCGGCGA
CCCTTGCGACAGTGACGCTTTCGCCGTTGCCTAAACCTATTTGAAGGAGTCTAGCAGCCGGAAATAGTCC
TGTTTTACGACTCCAAGTTTCCTGCGCAATACCAAATACATTCCACGCGGCGCCTGGACTTAGTGTTCGT
CTCCGCTATTCTCGCGATGACAGTAACCTCGGACCATCCTCGGTTGGGGTTATGCGGTACCAGTGCCGCT
CTGGTTTCGCCTCAAAAATCCACACTGATTAATAAGGATCAACCCGGGTAGTTCCGAAATTTTAACATTG
AACCTGAAGACGACCTAGCCTGTCAGAATCAGTGAGTTCGTTCTAGCAAGCTCTGGAAAGTGGACACTTT
AAAGAGTAGTTACCTCCGGGTCACTGTGTAGGCTCTACGATGTGTGTCGGCTGCTGGTCGTGTGACCATC
TGATTCGCGCTTATTTTAGAACGCATGTAAAGCCTGTTCGATAGTAACGGGTCTGTATTGAGAAAGACCC
CGTTCTCCTTACTTTACCGAACGGCTAGTGTTAGGTCGACGACGACGCTTCTTCTCCTGCCGTAGATCCT
TTTTTTCAACGAGCGCTTAAGGATCTACGATGGATACCGTCCCCAGGCGGGGACTAGCCCCGCTTCGTTT
AATGGTTGAATGATCTCTGGGGCTGAAATA
EOF

    if output="$("${BUILD_LMER}" -sequence "${fasta}" -freq "${freq}" -l 7 2>&1)"; then
        rc=0
    else
        rc=$?
    fi
    if [[ "${rc}" -ne 0 ]]; then
        printf 'FAIL: build_lmer_table exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi
    if [[ ! -s "${freq}" ]]; then
        printf 'FAIL: build_lmer_table did not write a non-empty frequency table\n' >&2
        return 1
    fi
    local lmer lmer_freq lmer_occ found_expected_lmer=0
    while IFS=$'\t' read -r lmer lmer_freq lmer_occ; do
        if [[ "${lmer}" == "${expected_lmer}" ]] && \
           [[ "${lmer_freq}" =~ ^[0-9]+$ ]] && (( lmer_freq >= 3 )); then
            found_expected_lmer=1
            break
        fi
    done < "${freq}"
    if [[ "${found_expected_lmer}" -ne 1 ]]; then
        printf 'FAIL: frequency table does not contain expected repeat l-mer %s with frequency >= 3\n' \
            "${expected_lmer}" >&2
        return 1
    fi

    if output="$("${REPEATSCOUT}" -sequence "${fasta}" -freq "${freq}" -output "${out}" -l 7 2>&1)"; then
        rc=0
    else
        rc=$?
    fi
    if [[ "${rc}" -ne 0 ]]; then
        printf 'FAIL: RepeatScout exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi
    if [[ ! -s "${out}" ]]; then
        printf 'FAIL: RepeatScout did not write a non-empty consensus file\n' >&2
        return 1
    fi

    local current_header="" current_seq=""
    local record_count=0 bad_header=0 found_consensus=0 observed=""
    local header_regex='^>R=[0-9]+$'
    while IFS= read -r line || [[ -n "${line}" ]]; do
        if [[ "${line}" == '>'* ]]; then
            if [[ -n "${current_header}" ]]; then
                record_count=$((record_count + 1))
                if [[ ! "${current_header}" =~ ${header_regex} ]]; then
                    bad_header=$((bad_header + 1))
                fi
                if [[ "${current_seq}" == *"${expected_consensus}"* ]]; then
                    found_consensus=1
                fi
                observed="${observed}${current_header} (${#current_seq} bp)"$'\n'
            fi
            current_header="${line}"
            current_seq=""
        else
            current_seq="${current_seq}${line}"
        fi
    done < "${out}"
    if [[ -n "${current_header}" ]]; then
        record_count=$((record_count + 1))
        if [[ ! "${current_header}" =~ ${header_regex} ]]; then
            bad_header=$((bad_header + 1))
        fi
        if [[ "${current_seq}" == *"${expected_consensus}"* ]]; then
            found_consensus=1
        fi
        observed="${observed}${current_header} (${#current_seq} bp)"$'\n'
    fi

    if (( record_count == 0 )); then
        printf 'FAIL: RepeatScout output contains no FASTA records\n' >&2
        return 1
    fi
    if (( bad_header > 0 )); then
        printf 'FAIL: RepeatScout output has malformed FASTA header(s):\n%s' \
            "${observed}" >&2
        return 1
    fi
    if (( found_consensus != 1 )); then
        printf 'FAIL: no RepeatScout FASTA record contains expected repeat consensus\nobserved records:\n%s' \
            "${observed}" >&2
        return 1
    fi

    printf 'PASS: build_lmer_table and RepeatScout recovered the expected repeat consensus\n'
}

test_missing_sequence_inputs() {
    local output rc missing

    if ! ensure_work_dir; then
        return 1
    fi
    missing="${WORK_DIR}/does-not-exist.fa"

    if output="$("${BUILD_LMER}" -sequence "${missing}" -freq "${WORK_DIR}/neg.freq" -l 7 2>&1)"; then
        rc=0
    else
        rc=$?
    fi
    if [[ "${rc}" -eq 0 ]]; then
        printf 'FAIL: build_lmer_table accepted nonexistent -sequence input: %s\n' \
            "${output}" >&2
        return 1
    fi

    if output="$("${REPEATSCOUT}" -sequence "${missing}" -freq "${WORK_DIR}/neg.freq" -output "${WORK_DIR}/neg.out" -l 7 2>&1)"; then
        rc=0
    else
        rc=$?
    fi
    if [[ "${rc}" -eq 0 ]]; then
        printf 'FAIL: RepeatScout accepted nonexistent -sequence input: %s\n' \
            "${output}" >&2
        return 1
    fi

    printf 'PASS: missing -sequence input is rejected with non-zero status\n'
}

main() {
    local failures=0

    if ! test_version_repeatscout; then
        failures=$((failures + 1))
    fi
    if ! test_version_build_lmer_table; then
        failures=$((failures + 1))
    fi
    if ! test_core_repeatscout_pipeline; then
        failures=$((failures + 1))
    fi
    if ! test_missing_sequence_inputs; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
