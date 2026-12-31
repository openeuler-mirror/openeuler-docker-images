#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"
BINARY="vapor.py"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

ensure_work_dir() {
    if [[ -z "${WORK_DIR}" ]]; then
        WORK_DIR="$(mktemp -d)"
    fi
}

write_reads() {
    local path="$1"
    local seq="$2"
    local nreads="$3"
    local qual i

    printf -v qual '%*s' "${#seq}" ''
    qual="${qual// /I}"
    : > "${path}"
    for ((i = 1; i <= nreads; i++)); do
        printf '@read_%d\n%s\n+\n%s\n' "${i}" "${seq}" "${qual}" >> "${path}"
    done
}

test_version() {
    local output rc=0

    ensure_work_dir

    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${BINARY}" >&2
        return 1
    fi

    output="$("${BINARY}" --version 2>"${WORK_DIR}/version.err")" || rc=$?

    if [[ "${rc}" -ne 1 ]]; then
        printf 'FAIL: version command exited %s, expected upstream exit status 1; stdout=<%s> stderr=<%s>\n' \
            "${rc}" "${output}" "$(<"${WORK_DIR}/version.err")" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${output}"
}

test_classification_discrimination() {
    local seq="ATGAAAGTAAAACTACTGGTTCTGTTATGTACATTTACAGCTACATATGCAGACACAATATGTATAGGCTACCATGCCAACAACTCGACCGACACTGTTGACACAGTACTTGAGAAGAATGTGACAGTGACACACTCTGTCAACCTACTTGAGGACAGTCACAATGGAAAACTATGTCTACTAAAAGGAATAGCCCCACTACAATTGGGT"
    local decoy="CCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCC"
    local nreads=20 rc=0 output
    local -a lines=()
    local line est_pid score slen mean nreads_out desc

    ensure_work_dir

    printf '>decoy_ref\n%s\n>target_ref\n%s\n' "${decoy}" "${seq}" > "${WORK_DIR}/ref_two.fa"
    write_reads "${WORK_DIR}/reads.fq" "${seq}" "${nreads}"

    output="$("${BINARY}" -fa "${WORK_DIR}/ref_two.fa" -fq "${WORK_DIR}/reads.fq" \
        -f 1.0 --return_best_n 2 2>"${WORK_DIR}/classify.err")" || rc=$?

    if [[ "${rc}" -ne 0 ]]; then
        printf 'FAIL: classification exited %s: %s\n' \
            "${rc}" "$(<"${WORK_DIR}/classify.err")" >&2
        return 1
    fi

    while IFS= read -r line; do
        lines+=("${line}")
    done <<< "${output}"

    if (( ${#lines[@]} != 1 )); then
        printf 'FAIL: expected exactly one hit line, got %s: <%s>\n' \
            "${#lines[@]}" "${output}" >&2
        return 1
    fi

    IFS=$'\t' read -r est_pid score slen mean nreads_out desc <<< "${lines[0]}"

    if [[ "${desc}" != ">target_ref" ]]; then
        printf 'FAIL: wrong reference selected: expected=<%s> actual=<%s>\n' \
            ">target_ref" "${desc}" >&2
        return 1
    fi

    if [[ "${output}" == *">decoy_ref"* ]]; then
        printf 'FAIL: non-matching decoy reference was reported as a hit: <%s>\n' \
            "${output}" >&2
        return 1
    fi

    if [[ "${slen}" != "${#seq}" ]]; then
        printf 'FAIL: query length mismatch: expected=<%s> actual=<%s>\n' \
            "${#seq}" "${slen}" >&2
        return 1
    fi

    if [[ "${nreads_out}" != "${nreads}" ]]; then
        printf 'FAIL: surviving read count mismatch: expected=<%s> actual=<%s>\n' \
            "${nreads}" "${nreads_out}" >&2
        return 1
    fi

    if [[ "${est_pid}" != "1.0" ]]; then
        printf 'FAIL: estimated identity mismatch for exact reads: expected=<1.0> actual=<%s>\n' \
            "${est_pid}" >&2
        return 1
    fi

    if ! [[ "${score}" =~ ^[0-9]+(\.[0-9]+)?$ && "${score}" != "0" && "${score}" != "0.0" ]]; then
        printf 'FAIL: invalid classification score: <%s>\n' "${score}" >&2
        return 1
    fi

    if ! [[ "${mean}" =~ ^[0-9]+(\.[0-9]+)?$ && "${mean}" != "0" && "${mean}" != "0.0" ]]; then
        printf 'FAIL: invalid mean score: <%s>\n' "${mean}" >&2
        return 1
    fi

    printf 'PASS: selected matching reference and rejected decoy: %s\n' "${lines[0]}"
}

test_mutated_reads_identity() {
    local seq="ATGAAAGTAAAACTACTGGTTCTGTTATGTACATTTACAGCTACATATGCAGACACAATATGTATAGGCTACCATGCCAACAACTCGACCGACACTGTTGACACAGTACTTGAGAAGAATGTGACAGTGACACACTCTGTCAACCTACTTGAGGACAGTCACAATGGAAAACTATGTCTACTAAAAGGAATAGCCCCACTACAATTGGGT"
    local pos=$(( ${#seq} / 2 ))
    local refbase="${seq:pos:1}"
    local mutbase mutseq
    local nreads=20 rc=0 output
    local -a lines=()
    local line est_pid score slen mean nreads_out desc

    case "${refbase}" in
        A) mutbase="C" ;;
        C) mutbase="G" ;;
        G) mutbase="T" ;;
        T) mutbase="A" ;;
        *) printf 'FAIL: unexpected reference base at position %s: <%s>\n' "${pos}" "${refbase}" >&2; return 1 ;;
    esac
    mutseq="${seq:0:pos}${mutbase}${seq:pos+1}"

    ensure_work_dir

    printf '>target_ref\n%s\n' "${seq}" > "${WORK_DIR}/ref_mut.fa"
    write_reads "${WORK_DIR}/mutated_reads.fq" "${mutseq}" "${nreads}"

    output="$("${BINARY}" -fa "${WORK_DIR}/ref_mut.fa" -fq "${WORK_DIR}/mutated_reads.fq" \
        -f 1.0 --return_best_n 2 2>"${WORK_DIR}/mutated.err")" || rc=$?

    if [[ "${rc}" -ne 0 ]]; then
        printf 'FAIL: mutated-read classification exited %s: %s\n' \
            "${rc}" "$(<"${WORK_DIR}/mutated.err")" >&2
        return 1
    fi

    while IFS= read -r line; do
        lines+=("${line}")
    done <<< "${output}"

    if (( ${#lines[@]} != 1 )); then
        printf 'FAIL: expected exactly one hit line for mutated reads, got %s: <%s>\n' \
            "${#lines[@]}" "${output}" >&2
        return 1
    fi

    IFS=$'\t' read -r est_pid score slen mean nreads_out desc <<< "${lines[0]}"

    if [[ "${desc}" != ">target_ref" ]]; then
        printf 'FAIL: wrong reference selected for mutated reads: expected=<%s> actual=<%s>\n' \
            ">target_ref" "${desc}" >&2
        return 1
    fi

    if [[ "${slen}" != "${#seq}" ]]; then
        printf 'FAIL: mutated query length mismatch: expected=<%s> actual=<%s>\n' \
            "${#seq}" "${slen}" >&2
        return 1
    fi

    if [[ "${nreads_out}" != "${nreads}" ]]; then
        printf 'FAIL: surviving mutated read count mismatch: expected=<%s> actual=<%s>\n' \
            "${nreads}" "${nreads_out}" >&2
        return 1
    fi

    if ! [[ "${est_pid}" =~ ^0\.[0-9]*[1-9][0-9]*$ ]]; then
        printf 'FAIL: expected identity strictly between 0 and 1 for mutated reads, got <%s>\n' \
            "${est_pid}" >&2
        return 1
    fi

    if ! [[ "${score}" =~ ^[0-9]+(\.[0-9]+)?$ && "${score}" != "0" && "${score}" != "0.0" ]]; then
        printf 'FAIL: invalid mutated-read score: <%s>\n' "${score}" >&2
        return 1
    fi

    if ! [[ "${mean}" =~ ^[0-9]+(\.[0-9]+)?$ && "${mean}" != "0" && "${mean}" != "0.0" ]]; then
        printf 'FAIL: invalid mutated-read mean score: <%s>\n' "${mean}" >&2
        return 1
    fi

    printf 'PASS: mutated reads reduce estimated identity below 1.0: %s\n' "${lines[0]}"
}

test_no_hit_rejected() {
    local seq="ATGAAAGTAAAACTACTGGTTCTGTTATGTACATTTACAGCTACATATGCAGACACAATATGTATAGGCTACCATGCCAACAACTCGACCGACACTGTTGACACAGTACTTGAGAAGAATGTGACAGTGACACACTCTGTCAACCTACTTGAGGACAGTCACAATGGAAAACTATGTCTACTAAAAGGAATAGCCCCACTACAATTGGGT"
    local unrelated="CCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCC"
    local nreads=20 rc=0 output err

    ensure_work_dir

    printf '>target_ref\n%s\n' "${seq}" > "${WORK_DIR}/ref_nohit.fa"
    write_reads "${WORK_DIR}/unrelated_reads.fq" "${unrelated}" "${nreads}"

    output="$("${BINARY}" -fa "${WORK_DIR}/ref_nohit.fa" -fq "${WORK_DIR}/unrelated_reads.fq" \
        -f 1.0 --return_best_n 2 2>"${WORK_DIR}/nohit.err")" || rc=$?
    err="$(<"${WORK_DIR}/nohit.err")"

    if [[ "${rc}" -ne 1 ]]; then
        printf 'FAIL: unrelated reads should exit 1 when no reads survive filtering, got %s; stdout=<%s> stderr=<%s>\n' \
            "${rc}" "${output}" "${err}" >&2
        return 1
    fi

    if [[ -n "${output}" ]]; then
        printf 'FAIL: unrelated reads should not report any hit, got stdout=<%s>\n' \
            "${output}" >&2
        return 1
    fi

    if [[ "${err}" != *"No virus found"* ]]; then
        printf 'FAIL: expected no-hit diagnostic from upstream, got stderr=<%s>\n' \
            "${err}" >&2
        return 1
    fi

    printf 'PASS: unrelated reads rejected with no hit reported\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_classification_discrimination; then
        failures=$((failures + 1))
    fi
    if ! test_mutated_reads_identity; then
        failures=$((failures + 1))
    fi
    if ! test_no_hit_rejected; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
