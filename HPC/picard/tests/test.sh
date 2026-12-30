#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

PICARD_JAR="${PICARD:-}"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_picard_env() {
    if [[ "${PICARD_JAR}" != "/opt/picard/picard.jar" ]]; then
        printf 'FAIL: PICARD environment mismatch: expected=</opt/picard/picard.jar> actual=<%s>\n' \
            "${PICARD_JAR}" >&2
        return 1
    fi
    if [[ ! -f "${PICARD_JAR}" ]]; then
        printf 'FAIL: Picard jar not found via PICARD: %s\n' "${PICARD_JAR}" >&2
        return 1
    fi
    printf 'PASS: PICARD environment points to jar: %s\n' "${PICARD_JAR}"
}

test_r_runtime() {
    local output rc

    if ! command -v Rscript >/dev/null 2>&1; then
        printf 'FAIL: Rscript not found in runtime image\n' >&2
        return 1
    fi

    if output="$(Rscript -e 'cat(1 + 1)' 2>&1)"; then
        rc=0
    else
        rc=$?
    fi

    if (( rc != 0 )); then
        printf 'FAIL: Rscript exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "2" ]]; then
        printf 'FAIL: Rscript result mismatch: expected=<2> actual=<%s>\n' \
            "${output}" >&2
        return 1
    fi

    printf 'PASS: R runtime executes expression: %s\n' "${output}"
}

test_version() {
    local dir="${WORK_DIR}/version"
    local fasta="${dir}/ref.fa"
    local dict="${dir}/ref.dict"
    local output rc version

    if [[ ! -f "${PICARD_JAR}" ]]; then
        printf 'FAIL: Picard jar not found: %s\n' "${PICARD_JAR}" >&2
        return 1
    fi

    mkdir -p "${dir}"
    printf '>chr1\nACGTACGTACGTACGTACGT\n' > "${fasta}"

    if output="$(java -jar "${PICARD_JAR}" CreateSequenceDictionary \
        "R=${fasta}" "O=${dict}" 2>&1)"; then
        rc=0
    else
        rc=$?
    fi

    if (( rc != 0 )); then
        printf 'FAIL: CreateSequenceDictionary exited %s while reporting version: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" =~ Picard[[:space:]]version:[[:space:]]+(Version:)?([^[:space:]]+) ]]; then
        version="${BASH_REMATCH[2]}"
    else
        printf 'FAIL: Picard version line not found in output: %s\n' "${output}" >&2
        return 1
    fi

    if [[ "${version}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${version}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${version}"
}

test_create_sequence_dictionary() {
    local dir="${WORK_DIR}/csd"
    local fasta="${dir}/ref.fa"
    local dict="${dir}/ref.dict"
    local output rc line
    local found_hd=0 found_chr1=0 found_chr2=0

    mkdir -p "${dir}"
    printf '>chr1 first contig\nACGTACGTACGTACGTACGT\n>chr2 second contig\nTTTTCCCC\n' > "${fasta}"

    if output="$(java -jar "${PICARD_JAR}" CreateSequenceDictionary \
        "R=${fasta}" "O=${dict}" 2>&1)"; then
        rc=0
    else
        rc=$?
    fi

    if (( rc != 0 )); then
        printf 'FAIL: CreateSequenceDictionary exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -s "${dict}" ]]; then
        printf 'FAIL: dictionary file was not created or is empty: %s\n' "${dict}" >&2
        return 1
    fi

    while IFS= read -r line || [[ -n "${line}" ]]; do
        if [[ "${line}" == @HD* ]]; then
            found_hd=1
        fi
        if [[ "${line}" == $'@SQ\tSN:chr1\tLN:20\t'* ]]; then
            found_chr1=1
        fi
        if [[ "${line}" == $'@SQ\tSN:chr2\tLN:8\t'* ]]; then
            found_chr2=1
        fi
    done < "${dict}"

    if (( found_hd == 0 || found_chr1 == 0 || found_chr2 == 0 )); then
        printf 'FAIL: dictionary content mismatch (hd=%s chr1=%s chr2=%s):\n%s\n' \
            "${found_hd}" "${found_chr1}" "${found_chr2}" \
            "$(cat "${dict}")" >&2
        return 1
    fi

    printf 'PASS: CreateSequenceDictionary generated expected sequence dictionary\n'
}

test_sort_sam() {
    local dir="${WORK_DIR}/sortsam"
    local input="${dir}/input.sam"
    local sorted="${dir}/sorted.sam"
    local output rc line first_read=""
    local found_header_order=0 found_read_b=0

    mkdir -p "${dir}"
    printf '%s\n' \
        $'@HD\tVN:1.6\tSO:unsorted' \
        $'@SQ\tSN:chr1\tLN:100' \
        $'readB\t0\tchr1\t50\t60\t4M\t*\t0\t0\tACGT\tIIII' \
        $'readA\t0\tchr1\t10\t60\t4M\t*\t0\t0\tTGCA\tIIII' \
        > "${input}"

    if output="$(java -jar "${PICARD_JAR}" SortSam \
        "INPUT=${input}" "OUTPUT=${sorted}" "SORT_ORDER=coordinate" 2>&1)"; then
        rc=0
    else
        rc=$?
    fi

    if (( rc != 0 )); then
        printf 'FAIL: SortSam exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -s "${sorted}" ]]; then
        printf 'FAIL: sorted SAM output was not created or is empty: %s\n' "${sorted}" >&2
        return 1
    fi

    while IFS= read -r line || [[ -n "${line}" ]]; do
        if [[ "${line}" == @HD* && "${line}" == *SO:coordinate* ]]; then
            found_header_order=1
        fi
        if [[ "${line}" != @* ]]; then
            if [[ -z "${first_read}" ]]; then
                first_read="${line%%$'\t'*}"
            fi
            if [[ "${line}" == readB$'\t'* ]]; then
                found_read_b=1
            fi
        fi
    done < "${sorted}"

    if [[ "${found_header_order}" -ne 1 ]]; then
        printf 'FAIL: sorted SAM header missing SO:coordinate\n' >&2
        return 1
    fi
    if [[ "${first_read}" != "readA" ]]; then
        printf 'FAIL: coordinate sort order mismatch: first read=<%s>, expected=<readA>\n' \
            "${first_read}" >&2
        return 1
    fi
    if (( found_read_b == 0 )); then
        printf 'FAIL: expected readB record missing from sorted SAM output\n' >&2
        return 1
    fi

    printf 'PASS: SortSam produced coordinate-sorted SAM output\n'
}

main() {
    local failures=0

    if ! WORK_DIR="$(mktemp -d)"; then
        printf 'FAIL: unable to create temporary directory\n' >&2
        return 1
    fi

    if ! test_picard_env; then
        failures=$((failures + 1))
    fi
    if ! test_r_runtime; then
        failures=$((failures + 1))
    fi
    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_create_sequence_dictionary; then
        failures=$((failures + 1))
    fi
    if ! test_sort_sam; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
