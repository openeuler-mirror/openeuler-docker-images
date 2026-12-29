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
    local out rc line rest version=""

    if ! command -v fastx_trimmer >/dev/null 2>&1; then
        printf 'FAIL: binary not found: fastx_trimmer\n' >&2
        return 1
    fi

    # fastx_trimmer -h prints usage and exits 1 in upstream 0.0.14.
    if out="$(fastx_trimmer -h 2>&1)"; then
        rc=0
    else
        rc=$?
    fi
    if [[ "${rc}" -ne 1 ]]; then
        printf 'FAIL: fastx_trimmer -h exited %s (expected 1): %s\n' \
            "${rc}" "${out}" >&2
        return 1
    fi

    while IFS= read -r line; do
        case "${line}" in
            "Part of FASTX Toolkit "*)
                rest="${line#Part of FASTX Toolkit }"
                version="${rest%% *}"
                break
                ;;
        esac
    done <<< "${out}"

    if [[ -z "${version}" ]]; then
        printf 'FAIL: version banner not found in fastx_trimmer -h output: %s\n' \
            "${out}" >&2
        return 1
    fi

    if [[ "${version}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${version}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${version}"
}

test_trimmer() {
    local input output log rc actual expected

    WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/fastx-test.XXXXXX")"
    input="${WORK_DIR}/in.fa"
    output="${WORK_DIR}/out.fa"
    log="${WORK_DIR}/trimmer.log"

    printf '>seq1\nACGTACGTAC\n' > "${input}"

    if fastx_trimmer -f 3 -l 8 -i "${input}" -o "${output}" > "${log}" 2>&1; then
        :
    else
        rc=$?
        printf 'FAIL: fastx_trimmer exited %s: %s\n' \
            "${rc}" "$(< "${log}")" >&2
        return 1
    fi

    if [[ ! -s "${output}" ]]; then
        printf 'FAIL: fastx_trimmer produced no output file\n' >&2
        return 1
    fi

    actual="$(< "${output}")"
    expected=$'>seq1\nGTACGT'
    if [[ "${actual}" != "${expected}" ]]; then
        printf 'FAIL: fastx_trimmer output mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${actual}" >&2
        return 1
    fi

    printf 'PASS: fastx_trimmer kept bases 3 to 8 of seq1 (GTACGT)\n'
}

test_fastq_to_fasta() {
    local input output log rc actual expected

    if [[ -z "${WORK_DIR}" ]]; then
        WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/fastx-test.XXXXXX")"
    fi
    input="${WORK_DIR}/in.fastq"
    output="${WORK_DIR}/out.fasta"
    log="${WORK_DIR}/fastq_to_fasta.log"

    printf '@read1\nACGTACGT\n+\nIIIIIIII\n' > "${input}"

    if fastq_to_fasta -i "${input}" -o "${output}" > "${log}" 2>&1; then
        :
    else
        rc=$?
        printf 'FAIL: fastq_to_fasta exited %s: %s\n' \
            "${rc}" "$(< "${log}")" >&2
        return 1
    fi

    if [[ ! -s "${output}" ]]; then
        printf 'FAIL: fastq_to_fasta produced no output file\n' >&2
        return 1
    fi

    actual="$(< "${output}")"
    expected=$'>read1\nACGTACGT'
    if [[ "${actual}" != "${expected}" ]]; then
        printf 'FAIL: fastq_to_fasta output mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${actual}" >&2
        return 1
    fi

    printf 'PASS: fastq_to_fasta converted read1 to FASTA\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_trimmer; then
        failures=$((failures + 1))
    fi
    if ! test_fastq_to_fasta; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
