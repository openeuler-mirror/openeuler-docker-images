#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local output rc actual_version

    if ! command -v RepeatModeler >/dev/null 2>&1; then
        printf 'FAIL: RepeatModeler executable not found in PATH\n' >&2
        return 1
    fi

    if output="$(RepeatModeler -version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: RepeatModeler -version exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    actual_version="${output#RepeatModeler version }"
    if [[ "${actual_version}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${actual_version}" >&2
        return 1
    fi

    printf 'PASS: exact RepeatModeler version: %s\n' "${output}"
}

test_build_database() {
    local build_dir input seq1 seq2 total_bp output rc translation
    local expected_translation expected_summary

    if ! command -v BuildDatabase >/dev/null 2>&1; then
        printf 'FAIL: BuildDatabase executable not found in PATH\n' >&2
        return 1
    fi

    build_dir="${WORK_DIR}/builddb"
    mkdir -p "${build_dir}"
    input="${build_dir}/input.fa"

    seq1="ACGTTGCATGCTAGTCAGTCCGATGCTAGCATCGATCGTAGCTAGGCTAGCACGTGACCTAG"
    seq2="GATTACAGGTCTGACCTAGTCAGTCCGATGCTAGCATCG"
    total_bp=$(( ${#seq1} + ${#seq2} ))

    {
        printf '>contig1 synthetic sequence one\n'
        printf '%s\n' "${seq1}"
        printf '>contig2 synthetic sequence two\n'
        printf '%s\n' "${seq2}"
    } > "${input}"

    if output="$(cd "${build_dir}" && BuildDatabase -name syntheticdb input.fa 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: BuildDatabase exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    expected_summary="Number of sequences (bp) added to database: 2 ( ${total_bp} bp )"
    if ! printf '%s\n' "${output}" | grep -Fqx "${expected_summary}"; then
        printf 'FAIL: BuildDatabase summary mismatch: expected=<%s>\n' \
            "${expected_summary}" >&2
        printf -- '--- BuildDatabase output ---\n%s\n' "${output}" >&2
        return 1
    fi

    expected_translation="$(printf 'contig1\t1\ncontig2\t2')"
    if [[ ! -s "${build_dir}/syntheticdb.translation" ]]; then
        printf 'FAIL: translation file missing or empty: %s\n' \
            "${build_dir}/syntheticdb.translation" >&2
        return 1
    fi
    translation="$(cat "${build_dir}/syntheticdb.translation")"
    if [[ "${translation}" != "${expected_translation}" ]]; then
        printf 'FAIL: translation mapping mismatch: expected=<%s> actual=<%s>\n' \
            "${expected_translation}" "${translation}" >&2
        return 1
    fi

    if [[ ! -s "${build_dir}/syntheticdb.nsq" && ! -s "${build_dir}/syntheticdb.00.nsq" ]]; then
        printf 'FAIL: BLAST nucleotide sequence file missing or empty for syntheticdb\n' >&2
        return 1
    fi

    printf 'PASS: BuildDatabase created BLAST database with 2 sequences (%s bp)\n' \
        "${total_bp}"
}

test_tandem_repeat_mask() {
    local trf_dir input masked_file flank unit repeat_seq output rc
    local masked_count input_len masked_len i

    if ! command -v TRFMask >/dev/null 2>&1; then
        printf 'FAIL: TRFMask executable not found in PATH\n' >&2
        return 1
    fi

    trf_dir="${WORK_DIR}/trfmask"
    mkdir -p "${trf_dir}"
    input="${trf_dir}/tandem.fa"
    masked_file="${input}.masked"

    flank="GATTACAGGTCTGACCTAGTCAGTCCGATGCTAGCATCGATCGTAGCTAGGCTAC"
    unit="ACGTTGCATGCTA"
    repeat_seq=""
    for (( i = 0; i < 20; i++ )); do
        repeat_seq="${repeat_seq}${unit}"
    done
    printf '>repeat_contig synthetic tandem repeat\n%s%s%s\n' \
        "${flank}" "${repeat_seq}" "${flank}" > "${input}"

    if output="$(cd "${trf_dir}" && TRFMask tandem.fa 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: TRFMask exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    masked_count="$(printf '%s\n' "${output}" |
        sed -n 's/^[[:space:]]*\([0-9][0-9]*\) Tandem Repeats Masked$/\1/p' |
        head -n 1)"
    if [[ ! "${masked_count}" =~ ^[0-9]+$ ]] || (( masked_count == 0 )); then
        printf 'FAIL: TRFMask did not report masked tandem repeats: %s\n' \
            "${output}" >&2
        return 1
    fi

    if [[ ! -s "${masked_file}" ]]; then
        printf 'FAIL: TRFMask masked output missing or empty: %s\n' "${masked_file}" >&2
        return 1
    fi

    if ! grep -q '^>repeat_contig' "${masked_file}"; then
        printf 'FAIL: TRFMask output lost the FASTA header\n' >&2
        return 1
    fi

    input_len="$(awk '!/^>/ { gsub(/[[:space:]]/, ""); n += length($0) } END { print n + 0 }' "${input}")"
    masked_len="$(awk '!/^>/ { gsub(/[[:space:]]/, ""); n += length($0) } END { print n + 0 }' "${masked_file}")"
    if [[ "${masked_len}" != "${input_len}" ]]; then
        printf 'FAIL: TRFMask changed sequence length: input=<%s> masked=<%s>\n' \
            "${input_len}" "${masked_len}" >&2
        return 1
    fi

    if ! grep -Eq 'N{10,}' "${masked_file}"; then
        printf 'FAIL: TRFMask did not replace tandem repeat with N run\n' >&2
        return 1
    fi
    if ! grep -Eq '[ACGT]' "${masked_file}"; then
        printf 'FAIL: TRFMask masked the entire sequence instead of only repeats\n' >&2
        return 1
    fi

    printf 'PASS: TRFMask masked %s tandem repeat region(s) while preserving sequence length\n' \
        "${masked_count}"
}

main() {
    local failures=0

    WORK_DIR="$(mktemp -d)" || {
        printf 'FAIL: could not create temporary directory\n' >&2
        return 1
    }

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_build_database; then
        failures=$((failures + 1))
    fi
    if ! test_tandem_repeat_mask; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
