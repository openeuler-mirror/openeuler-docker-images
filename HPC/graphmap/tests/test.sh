#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="graphmap2"
WORK_DIR=""

FWD_SEQ="TCTGTAGTAATACGTAAGCGATTGCGACCATGGCCTGATGGGATAGTGATTTCCGCCAGACGCCCTTGGATACGTCGTTTAAGTTAGGAAAGCAGCCGGTGCACCGTTCCGCGGAATTCGTCCAAGGGCCCGGAAACTGGGCTAAACTCCGGGAAACTGAACCACGCCTGTCTCCGGAAAGGGGTAGCGGTTACTGAACTCCGCCAGATTTGCACTGAGCCTACAGTTTAAGCGCAAGAGAGAAGTGGAGAGGCAGGGATTAACAGGTCGCTTTCCTCCTTCCACGTACTACTTGTAGCATAGCGGAAACCTGAGGCATC"
REV_SEQ="GATGCCTCAGGTTTCCGCTATGCTACAAGTAGTACGTGGAAGGAGGAAAGCGACCTGTTAATCCCTGCCTCTCCACTTCTCTCTTGCGCTTAAACTGTAGGCTCAGTGCAAATCTGGCGGAGTTCAGTAACCGCTACCCCTTTCCGGAGACAGGCGTGGTTCAGTTTCCCGGAGTTTAGCCCAGTTTCCGGGCCCTTGGACGAATTCCGCGGAACGGTGCACCGGCTGCTTTCCTAACTTAAACGACGTATCCAAGGGCGTCTGGCGGAAATCACTATCCCATCAGGCCATGGTCGCAATCGCTTACGTATTACTACAGA"

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

# GraphMap2 has no --version flag. Running `graphmap2` with no arguments prints
# usage, licence, `Version: <GRAPHMAP_CURRENT_VERSION>` and build date to stderr
# and then exits 1 (src/main.cc). Upstream tag v0.6.4 still defines
# GRAPHMAP_CURRENT_VERSION as "v0.6.5" in src/program_parameters.h, so the exact
# string reported by the pinned v0.6.4 release is v0.6.5; every other release is
# expected to report exactly v<EXPECTED_VERSION>.
test_version() {
    local output rc reported expected_reported line

    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${BINARY}" >&2
        return 1
    fi

    output="$("${BINARY}" 2>&1)"
    rc=$?
    if [[ "${rc}" -ne 1 ]]; then
        printf 'FAIL: %s with no arguments exited %s (expected 1 per upstream main.cc)\n' \
            "${BINARY}" "${rc}" >&2
        return 1
    fi

    reported=""
    while IFS= read -r line; do
        if [[ "${line}" == Version:\ * ]]; then
            reported="${line#Version: }"
            break
        fi
    done <<< "${output}"

    if [[ -z "${reported}" ]]; then
        printf 'FAIL: no Version line in graphmap2 output: %s\n' "${output}" >&2
        return 1
    fi

    case "${EXPECTED_VERSION}" in
        0.6.4)
            expected_reported="v0.6.5"
            ;;
        *)
            expected_reported="v${EXPECTED_VERSION}"
            ;;
    esac

    if [[ "${reported}" != "${expected_reported}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${expected_reported}" "${reported}" >&2
        return 1
    fi

    printf 'PASS: exact reported version: %s\n' "${reported}"
}

# Map two synthetic reads (forward and reverse-complement exact substrings of a
# deterministic 1200 bp reference) with the semiglobal Myers algorithm and check
# the real SAM alignment output: reference header, mapping coordinates, CIGAR,
# orientation flag and edit distance.
test_align_sam() {
    local ref_file reads_file sam_file output rc line
    local has_sq=0 fwd_seen=0 rev_seen=0
    local fwd_flag="" fwd_rname="" fwd_pos="" fwd_cigar="" fwd_seq="" fwd_nm=""
    local rev_flag="" rev_rname="" rev_pos="" rev_cigar="" rev_seq="" rev_nm=""
    local nm_field i
    local -a fields

    WORK_DIR="$(mktemp -d)"
    ref_file="${WORK_DIR}/ref.fa"
    reads_file="${WORK_DIR}/reads.fa"
    sam_file="${WORK_DIR}/out.sam"

    cat > "${ref_file}" <<'REF_EOF'
>chrTest
GGTCGAAGTATACTGTTTATGGTAAGGCTGTTCTGTTCACTGACACCCGGTAAAGCAATAAGATGGTAACTCGGATGAGGCTAACCCCGTCGAGTAGTCTGACGTAAAGACTCCTATGGCACCTCTGACTCGATTCGGGTAGGCCGTCGATGACATGGATTTATCGTTGTTAGTCTCTCATTTTGGGTAGGTAGCCCGTATGGTTAGCCCGAGTACCTCTCTTACCGTACGACTTATCCAACCCACCCGCTCTACTACATTACGTACCCGCACCCTACCTAGTAAACACGCCTTCGTAGGTCTGTAGTAATACGTAAGCGATTGCGACCATGGCCTGATGGGATAGTGATTTCCGCCAGACGCCCTTGGATACGTCGTTTAAGTTAGGAAAGCAGCCGGTGCACCGTTCCGCGGAATTCGTCCAAGGGCCCGGAAACTGGGCTAAACTCCGGGAAACTGAACCACGCCTGTCTCCGGAAAGGGGTAGCGGTTACTGAACTCCGCCAGATTTGCACTGAGCCTACAGTTTAAGCGCAAGAGAGAAGTGGAGAGGCAGGGATTAACAGGTCGCTTTCCTCCTTCCACGTACTACTTGTAGCATAGCGGAAACCTGAGGCATCTTTACGTATTTCCACAGGGGCTGGTAGAGAAATAGCATCTTATGGCTCACGACAGTAGGGCCGGTGGGACGATGACTCTTTTCCAACAGCGCCTGGTTCCTTGGCTCCGTGCTATAATTGGAACTTACGGAGATCTGTTATGTCTCATACCTATTAAGCTGCCTCAGTTGCCTGAGAGGCTTCGAATGCCATGCTATGCCGTAAACTCTCCAGGTAAGGGGTAACTTGTGGGAATGTTAGAAGCAGACATCTCCGAGAGCGCCATCCGCGTTTGTCGCTGTGTATCGGCTCTGCAATATATTGGTAGTAGACTTCACCTTGTCTATTGCCGGCTACGGTGTGGCCAAATTGGTGGGGCTCCCAGTCGGCACATTCTTTTTTTGACAGTAACTCTCTGTTGAATGGGGGTTTATGGTACAGTCGCCCTTTGGCCTTTACAGGCGACGGGAGTTTGAGCCGATTTATTAAGGACTGGCCTCACATGCGTTTATCACCCTTTTGTCAAGGATCGCTAGGAACTAGCATGGATGTACCTGGCAGACGTGAATGGACACGTTTCTGTGTGTAAGACATAGCTCCG
REF_EOF

    cat > "${reads_file}" <<READS_EOF
>read_fwd
${FWD_SEQ}
>read_rev
${REV_SEQ}
READS_EOF

    if output="$("${BINARY}" align -r "${ref_file}" -d "${reads_file}" \
            -o "${sam_file}" -t 1 -v 0 -a sg 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: graphmap2 align exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -s "${sam_file}" ]]; then
        printf 'FAIL: align did not produce a non-empty SAM output file\n' >&2
        return 1
    fi

    while IFS= read -r line; do
        if [[ "${line}" == $'@SQ\tSN:chrTest\tLN:1200' ]]; then
            has_sq=1
        fi
        if [[ "${line}" == @* ]]; then
            continue
        fi
        IFS=$'\t' read -r -a fields <<< "${line}"
        if (( ${#fields[@]} < 11 )); then
            continue
        fi
        nm_field=""
        for ((i=11; i<${#fields[@]}; i++)); do
            if [[ "${fields[i]}" == NM:i:* ]]; then
                nm_field="${fields[i]#NM:i:}"
            fi
        done
        if [[ "${fields[0]}" == "read_fwd" ]]; then
            fwd_seen=1
            fwd_flag="${fields[1]}"
            fwd_rname="${fields[2]}"
            fwd_pos="${fields[3]}"
            fwd_cigar="${fields[5]}"
            fwd_seq="${fields[9]}"
            fwd_nm="${nm_field}"
        elif [[ "${fields[0]}" == "read_rev" ]]; then
            rev_seen=1
            rev_flag="${fields[1]}"
            rev_rname="${fields[2]}"
            rev_pos="${fields[3]}"
            rev_cigar="${fields[5]}"
            rev_seq="${fields[9]}"
            rev_nm="${nm_field}"
        fi
    done < "${sam_file}"

    if [[ "${has_sq}" -ne 1 ]]; then
        printf 'FAIL: SAM header missing @SQ SN:chrTest LN:1200\n' >&2
        return 1
    fi
    if [[ "${fwd_seen}" -ne 1 ]]; then
        printf 'FAIL: forward read record missing from SAM output\n' >&2
        return 1
    fi
    if [[ "${fwd_flag}" != "0" || "${fwd_rname}" != "chrTest" || \
          "${fwd_pos}" != "301" || "${fwd_cigar}" != "320M" || \
          "${fwd_nm}" != "0" || "${fwd_seq}" != "${FWD_SEQ}" ]]; then
        printf 'FAIL: forward alignment mismatch: flag=<%s> rname=<%s> pos=<%s> cigar=<%s> NM=<%s>\n' \
            "${fwd_flag}" "${fwd_rname}" "${fwd_pos}" "${fwd_cigar}" "${fwd_nm}" >&2
        return 1
    fi
    if [[ "${rev_seen}" -ne 1 ]]; then
        printf 'FAIL: reverse read record missing from SAM output\n' >&2
        return 1
    fi
    if [[ "${rev_flag}" != "16" || "${rev_rname}" != "chrTest" || \
          -z "${rev_pos}" || "${rev_pos}" == "0" || \
          "${rev_cigar}" != "320M" || "${rev_nm}" != "0" || \
          "${rev_seq}" != "${FWD_SEQ}" ]]; then
        printf 'FAIL: reverse alignment mismatch: flag=<%s> rname=<%s> pos=<%s> cigar=<%s> NM=<%s>\n' \
            "${rev_flag}" "${rev_rname}" "${rev_pos}" "${rev_cigar}" "${rev_nm}" >&2
        return 1
    fi

    printf 'PASS: real SAM mapping of forward and reverse reads at expected locus\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_align_sam; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
