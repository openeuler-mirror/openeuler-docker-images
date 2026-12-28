#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

KRAKEN2_BIN="kraken2"
KRAKEN2_BUILD_BIN="kraken2-build"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local output rc first_line

    if ! command -v "${KRAKEN2_BIN}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${KRAKEN2_BIN}" >&2
        return 1
    fi

    if output="$("${KRAKEN2_BIN}" --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: kraken2 --version exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    first_line="${output%%$'\n'*}"
    if [[ "${first_line}" != "Kraken version ${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "Kraken version ${EXPECTED_VERSION}" "${first_line}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${first_line}"
}

test_build_and_classify() {
    local db ref_fa query_fa out_file report_file output rc
    local seq
    local out_line report_ok

    if ! command -v "${KRAKEN2_BUILD_BIN}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${KRAKEN2_BUILD_BIN}" >&2
        return 1
    fi

    WORK_DIR="$(mktemp -d)"
    db="${WORK_DIR}/db"
    ref_fa="${WORK_DIR}/reference.fa"
    query_fa="${WORK_DIR}/query.fa"
    out_file="${WORK_DIR}/classify.out"
    report_file="${WORK_DIR}/report.txt"

    mkdir -p "${db}/taxonomy"

    printf '1\t|\t1\t|\tno rank\t|\n2\t|\t1\t|\tspecies\t|\n' \
        > "${db}/taxonomy/nodes.dmp"
    printf '1\t|\troot\t|\t\t|\tscientific name\t|\n2\t|\tTest organism\t|\t\t|\tscientific name\t|\n' \
        > "${db}/taxonomy/names.dmp"

    seq="ACCCCTGCTCGCCTTTGTCGACACGATATAGCGGAGGTGAGCAGTCTCGAACAATATCAAATCTTGTGAA"
    seq+="GTCCGACTCTCGTTGCGCACAAGCCTCCGATGCTAACCAGGGGCACGTACAGAGTAACCGTAAGGCGGGG"
    seq+="AGGGCAGGACGGGTCCATGGAAGACGATTCTCGGCTGCTAATTTTAGGGATGATACCCAGGAAGCCATTC"
    seq+="AATAGACACGTGCAAAAAGGTTCAGTGGTAACCAGGCTTATCCATCTTTGATTTAATCTGAGATTCCGAC"
    seq+="GTTCTATCCGCCATCAGATTGGCGGCGAGGTTCCGTAACCACGATTTGGCGTTGCTTGTAGATATAGCTA"
    seq+="AACCATTCCTATCTCACCTCTTCCCGAAAGTTTCCGATGCGGTTGAACAGGCGAGAGTAAGAATGCGGCG"

    {
        printf '>ref1|kraken:taxid|2\n'
        printf '%s\n' "${seq}"
    } > "${ref_fa}"
    {
        printf '>query1\n'
        printf '%s\n' "${seq}"
    } > "${query_fa}"

    if output="$("${KRAKEN2_BUILD_BIN}" --add-to-library "${ref_fa}" \
            --no-masking --db "${db}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: kraken2-build --add-to-library exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if output="$("${KRAKEN2_BUILD_BIN}" --build --db "${db}" \
            --threads 1 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: kraken2-build --build exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if output="$("${KRAKEN2_BIN}" --db "${db}" --output "${out_file}" \
            --report "${report_file}" --minimum-hit-groups 1 \
            "${query_fa}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: kraken2 classify exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -s "${out_file}" ]]; then
        printf 'FAIL: classification output is missing or empty: %s\n' \
            "${out_file}" >&2
        return 1
    fi

    out_line="$(awk -F '\t' 'NR == 1 { print $1 "|" $2 "|" $3 "|" $4 }' "${out_file}")"
    if [[ "${out_line}" != "C|query1|2|420" ]]; then
        printf 'FAIL: unexpected classification result: expected=<%s> actual=<%s>\n' \
            "C|query1|2|420" "${out_line}" >&2
        printf 'classification output:\n%s\n' "$(cat "${out_file}")" >&2
        return 1
    fi

    if [[ ! -s "${report_file}" ]]; then
        printf 'FAIL: classification report is missing or empty: %s\n' \
            "${report_file}" >&2
        return 1
    fi

    if awk -F '\t' '$5 == 2 && $6 ~ /Test organism/ { found = 1 } END { exit !found }' \
            "${report_file}"; then
        report_ok=1
    else
        report_ok=0
    fi
    if [[ "${report_ok}" != "1" ]]; then
        printf 'FAIL: report does not show taxid 2 (Test organism)\n' >&2
        printf 'report contents:\n%s\n' "$(cat "${report_file}")" >&2
        return 1
    fi

    printf 'PASS: custom database build and classification assigned query1 to taxid 2\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_build_and_classify; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
