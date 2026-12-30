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

version_matches_expected() {
    local reported="$1"

    if [[ "${reported}" == "${EXPECTED_VERSION}" ]]; then
        return 0
    fi
    if [[ "${reported}" =~ ^([0-9]+\.[0-9]+\.[0-9]+)-r[0-9]+$ ]] && \
        [[ "${BASH_REMATCH[1]}" == "${EXPECTED_VERSION}" ]]; then
        return 0
    fi
    return 1
}

test_version() {
    local output rc line reported=""

    output="$(psmc 2>&1)"
    rc=$?
    if (( rc != 1 )); then
        printf 'FAIL: psmc usage exited %s, expected 1: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    while IFS= read -r line; do
        if [[ "${line}" == Version:* ]]; then
            reported="${line#Version: }"
        fi
    done <<< "${output}"

    if [[ -z "${reported}" ]]; then
        printf 'FAIL: psmc usage did not report a Version line: %s\n' "${output}" >&2
        return 1
    fi
    if ! version_matches_expected "${reported}"; then
        printf 'FAIL: psmc version mismatch: expected=<%s> reported=<%s>\n' \
            "${EXPECTED_VERSION}" "${reported}" >&2
        return 1
    fi

    printf 'PASS: psmc reports exact upstream version %s\n' "${reported}"
}

test_fq2psmcfa() {
    local input="${WORK_DIR}/input.fq"
    local err="${WORK_DIR}/fq2psmcfa.err"
    local seq qual output expected rc

    seq="$(printf 'A%.0s' {1..100})"
    seq="${seq:0:10}M${seq:11}"
    qual="$(printf 'I%.0s' {1..100})"
    {
        printf '@read1\n'
        printf '%s\n' "${seq}"
        printf '+\n'
        printf '%s\n' "${qual}"
    } > "${input}"

    output="$(fq2psmcfa -q20 -g 100 -s 10 "${input}" 2>"${err}")"
    rc=$?
    if (( rc != 0 )); then
        printf 'FAIL: fq2psmcfa exited %s: %s\n' "${rc}" "$(<"${err}")" >&2
        return 1
    fi

    expected=$'>read1\nTKTTTTTTTT'
    if [[ "${output}" != "${expected}" ]]; then
        printf 'FAIL: fq2psmcfa output mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${output}" >&2
        return 1
    fi

    printf 'PASS: fq2psmcfa converts FASTQ heterozygote into expected psmcfa bins\n'
}

test_psmc_inference() {
    local input="${WORK_DIR}/inference.psmcfa"
    local outfile="${WORK_DIR}/inference.psmc"
    local err="${WORK_DIR}/psmc.err"
    local output rc line i linebuf="" version_reported=""
    local has_sum=0 has_tr=0 has_rs=0 has_pa=0 has_end=0
    local mm_version_prefix=$'MM\tVersion: '
    local mm_seqs_expected=$'MM\tn_seqs:1, sum_L:1000, sum_n:20'

    {
        printf '>chr1\n'
        for ((i = 1; i <= 1000; i++)); do
            if (( i % 50 == 0 )); then
                linebuf+="K"
            else
                linebuf+="T"
            fi
            if (( i % 60 == 0 )); then
                printf '%s\n' "${linebuf}"
                linebuf=""
            fi
        done
        if [[ -n "${linebuf}" ]]; then
            printf '%s\n' "${linebuf}"
        fi
    } > "${input}"

    psmc -N2 -t5 -r5 -p "4+5*3+4" -o "${outfile}" "${input}" 2>"${err}"
    rc=$?
    if (( rc != 0 )); then
        printf 'FAIL: psmc inference exited %s: %s\n' "${rc}" "$(<"${err}")" >&2
        return 1
    fi
    if [[ ! -s "${outfile}" ]]; then
        printf 'FAIL: psmc did not write output file %s\n' "${outfile}" >&2
        return 1
    fi

    output="$(<"${outfile}")"
    while IFS= read -r line; do
        if [[ "${line}" == "${mm_version_prefix}"* ]]; then
            version_reported="${line#"${mm_version_prefix}"}"
        elif [[ "${line}" == "${mm_seqs_expected}" ]]; then
            has_sum=1
        elif [[ "${line}" == $'TR\t'* ]]; then
            has_tr=1
        elif [[ "${line}" == $'RS\t'* ]]; then
            has_rs=1
        elif [[ "${line}" == $'PA\t'* ]]; then
            has_pa=1
        elif [[ "${line}" == "//" ]]; then
            has_end=1
        fi
    done <<< "${output}"

    if [[ -z "${version_reported}" ]] || ! version_matches_expected "${version_reported}"; then
        printf 'FAIL: psmc output version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${version_reported}" >&2
        return 1
    fi
    if (( has_sum != 1 || has_tr != 1 || has_rs != 1 || has_pa != 1 || has_end != 1 )); then
        printf 'FAIL: psmc output missing expected records: sum=%s tr=%s rs=%s pa=%s end=%s\n' \
            "${has_sum}" "${has_tr}" "${has_rs}" "${has_pa}" "${has_end}" >&2
        return 1
    fi

    printf 'PASS: psmc inference emits version, summary, TR/RS/PA records and terminator\n'
}

test_splitfa() {
    local input="${WORK_DIR}/split.fa"
    local outfile="${WORK_DIR}/split.out"
    local err="${WORK_DIR}/splitfa.err"
    local output expected rc

    {
        printf '>chr1\n'
        printf 'AAAAAAAAAABBBBBBBBBBCCCCCCCCCCDDDDDDDDDDEEEEEEEEEE\n'
    } > "${input}"

    splitfa "${input}" 20 > "${outfile}" 2>"${err}"
    rc=$?
    if (( rc != 0 )); then
        printf 'FAIL: splitfa exited %s: %s\n' "${rc}" "$(<"${err}")" >&2
        return 1
    fi

    output="$(<"${outfile}")"
    expected=$'>chr1_1\nAAAAAAAAAABBBBBBBBBB\n>chr1_2\nCCCCCCCCCCDDDDDDDDDD\n>chr1_3\nEEEEEEEEEE'
    if [[ "${output}" != "${expected}" ]]; then
        printf 'FAIL: splitfa output mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${output}" >&2
        return 1
    fi

    printf 'PASS: splitfa splits sequence into expected 20/20/10 chunks\n'
}

test_cald() {
    local u="" v="" x="" y="" i
    local output rc tag f1 f2 f3

    for ((i = 0; i < 40; i++)); do
        if (( i % 2 == 0 )); then
            u+="AAAAAAAAAA"
            v+="CAAAAAAAAA"
            x+="CAAAAAAAAA"
            y+="AAAAAAAAAA"
        else
            u+="AAAAAAAAAA"
            v+="CAAAAAAAAA"
            x+="AAAAAAAAAA"
            y+="CAAAAAAAAA"
        fi
    done
    printf '>u\n%s\n' "${u}" > "${WORK_DIR}/u.fa"
    printf '>v\n%s\n' "${v}" > "${WORK_DIR}/v.fa"
    printf '>x\n%s\n' "${x}" > "${WORK_DIR}/x.fa"
    printf '>y\n%s\n' "${y}" > "${WORK_DIR}/y.fa"

    output="$(calD -w 100 "${WORK_DIR}/u.fa" "${WORK_DIR}/v.fa" \
        "${WORK_DIR}/x.fa" "${WORK_DIR}/y.fa" 2>"${WORK_DIR}/cald.err")"
    rc=$?
    if (( rc != 0 )); then
        printf 'FAIL: calD exited %s: %s\n' "${rc}" "$(<"${WORK_DIR}/cald.err")" >&2
        return 1
    fi

    IFS=$'\t' read -r tag f1 f2 f3 <<< "${output}"
    if [[ "${tag}" != "D4" ]] || \
        [[ ! "${f1}" =~ ^-?[0-9]+(\.[0-9]+)?([eE][+-]?[0-9]+)?$ ]] || \
        [[ ! "${f2}" =~ ^-?[0-9]+(\.[0-9]+)?([eE][+-]?[0-9]+)?$ ]] || \
        [[ ! "${f3}" =~ ^-?[0-9]+(\.[0-9]+)?([eE][+-]?[0-9]+)?$ ]]; then
        printf 'FAIL: calD produced unexpected D4 output: <%s>\n' "${output}" >&2
        return 1
    fi

    printf 'PASS: calD computes D4 statistic line from four sequences\n'
}

test_mutdiff() {
    local output expected rc

    printf '>s1\nAAAAAAAAAA\n' > "${WORK_DIR}/m1.fa"
    printf '>s2\nAAAACAAAAA\n' > "${WORK_DIR}/m2.fa"
    printf '>s3\nAAAAAAAAAA\n' > "${WORK_DIR}/m3.fa"

    output="$(mutDiff -l "${WORK_DIR}/m1.fa" "${WORK_DIR}/m2.fa" \
        "${WORK_DIR}/m3.fa" 2>"${WORK_DIR}/mutdiff.err")"
    rc=$?
    if (( rc != 0 )); then
        printf 'FAIL: mutDiff exited %s: %s\n' "${rc}" "$(<"${WORK_DIR}/mutdiff.err")" >&2
        return 1
    fi

    expected=$'s1\t5\t1\t0'
    if [[ "${output}" != "${expected}" ]]; then
        printf 'FAIL: mutDiff output mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${output}" >&2
        return 1
    fi

    printf 'PASS: mutDiff lists expected mutation site and allele pattern\n'
}

main() {
    local failures=0

    WORK_DIR="$(mktemp -d)"
    if [[ -z "${WORK_DIR}" || ! -d "${WORK_DIR}" ]]; then
        printf 'FAIL: could not create temporary directory\n' >&2
        return 1
    fi

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_fq2psmcfa; then
        failures=$((failures + 1))
    fi
    if ! test_psmc_inference; then
        failures=$((failures + 1))
    fi
    if ! test_splitfa; then
        failures=$((failures + 1))
    fi
    if ! test_cald; then
        failures=$((failures + 1))
    fi
    if ! test_mutdiff; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
