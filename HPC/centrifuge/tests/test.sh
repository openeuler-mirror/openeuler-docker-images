#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

CENTRIFUGE="centrifuge"
CENTRIFUGE_BUILD="centrifuge-build"
CENTRIFUGE_INSPECT="centrifuge-inspect"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local output rc version

    if ! command -v "${CENTRIFUGE}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found on PATH: %s\n' "${CENTRIFUGE}" >&2
        return 1
    fi

    output="$("${CENTRIFUGE}" --version 2>&1)"
    rc=$?
    if (( rc != 0 )); then
        printf 'FAIL: %s --version exited %s:\n%s\n' \
            "${CENTRIFUGE}" "${rc}" "${output}" >&2
        return 1
    fi

    version="$(printf '%s\n' "${output}" \
        | sed -n 's/.* version \([0-9][0-9A-Za-z._-]*\).*/\1/p' \
        | sed -n '1p')"
    if [[ -z "${version}" ]]; then
        printf 'FAIL: could not extract version from output:\n%s\n' \
            "${output}" >&2
        return 1
    fi

    if [[ "${version}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${version}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${version}"
}

test_index_and_classify() {
    local build_output build_rc classify_output classify_rc inspect_output inspect_rc

    if ! command -v "${CENTRIFUGE_BUILD}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found on PATH: %s\n' "${CENTRIFUGE_BUILD}" >&2
        return 1
    fi
    if ! command -v "${CENTRIFUGE_INSPECT}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found on PATH: %s\n' "${CENTRIFUGE_INSPECT}" >&2
        return 1
    fi

    WORK_DIR="$(mktemp -d)"
    if [[ -z "${WORK_DIR}" || ! -d "${WORK_DIR}" ]]; then
        printf 'FAIL: could not create temporary work directory\n' >&2
        return 1
    fi

    printf 'refA\t2\nrefB\t3\n' > "${WORK_DIR}/conversion.tsv"
    printf '1\t|\t1\t|\troot\n2\t|\t1\t|\tspecies\n3\t|\t1\t|\tspecies\n' \
        > "${WORK_DIR}/nodes.dmp"
    printf '1\t|\troot\t|\t\t|\tscientific name\t|\n2\t|\trefA\t|\t\t|\tscientific name\t|\n3\t|\trefB\t|\t\t|\tscientific name\t|\n' \
        > "${WORK_DIR}/names.dmp"
    cat > "${WORK_DIR}/reference.fa" <<'EOF'
>refA
GGACGCTCTGCTTTGTTACCAATGAGAAGGGCGCTGAATCCTCGAAAATCCTGACCCTTTTAATTCATGCTCCCTTACTC
ACGAGAGATGATGATCGTTGATATTTCCCTGGACTGTGTGGGGTCTCAGAGACCACTATGGGGCACTCTCGTCAGGCTTC
GATCCTCCCCAGGCCCCTACACCCAATGTGGAACCGGGGTCCCGAATGAAAATGCTGCTGTTCCCTGGAGGTGTTTTCCT
CGCGACCACGTTCCCTCATGTTTCCCTATTAACGAAGGGTGATGATAGTGCTAAGACGGTCCCTGTACGGTGTTGTTTCT
GACAGACGTGTTTTGGGCCTTTTCGTTCCATTGCCGCCAGCAGTTTTGACAGGATTTCCCCAGGGAGCAAACTTTTCGAT
GGAAACGGGTTTTGGCCGAATTGTCTTTCTCAGTGCTGTGTTCGTCGTGTTTCACTCACGGTACCAAAACACCTTGATTA
TTGTTCCACCCTCCATAAGGCCGTCGTGACTTCAAGGGCTTTCCCCTCAAACTTTGTTTCTTGGTTCTACGGGCTG
>refB
GTCCACGCAGCCGCTGACAGACACACCATGAGAACCCCCATGCTGCTCGCCCTGCTGGCCCTGGCCACACTCTGCCTCGC
TGGCCGGGCAGATGCAAAGCCTGGTGATGCAGAGTCGGGCAAAGGCGCAGCCTTCGTGTCCAAGCAGGAGGGCAGCGAGG
GATCCTCCCCAGGCCCCTACACCCAATGTGGAACCGGGGTCCCGAATGAAAATGCTGCTGTTCCCTGGAGGTGTTTTCCT
TGGTGAAGAGACTCAGGCGCTACCTGGACCACTGGCTGGGAGCCCCAGCCCCCTACCCAGATCCGCTGGAGCCCAAGAGG
GAGGTGTGTGAGCTCAACCCTGACTGTGACGAGCTAGCTGACCACATCGGCTTCCAGGAAGCCTATCGGCGCTTCTACGG
CCCAGTCTAGAGCTTGCAGCCCTGCCCACCTGGCTGGCAGCCCCCAGCTCTGGCTTCTCTCCAGGACCCCTCCCCTCCCC
GTCATCCCCGCTGCTCTAGAATAAACTCCAGAAGAGG
EOF
    cat > "${WORK_DIR}/reads.fa" <<'EOF'
>readA
GGACGCTCTGCTTTGTTACCAATGAGAAGGGCGCTGAATCCTCGAAAATCCTGACCCTTTTAATTCATGCTCCCTTACTC
>readB
TGGCCGGGCAGATGCAAAGCCTGGTGATGCAGAGTCGGGCAAAGGCGCAGCCTTCGTGTCCAAGCAGGAGGGCAGCGAGG
EOF

    build_output="$(cd "${WORK_DIR}" && "${CENTRIFUGE_BUILD}" \
        --conversion-table conversion.tsv \
        --taxonomy-tree nodes.dmp \
        --name-table names.dmp \
        reference.fa idx 2>&1)"
    build_rc=$?
    if (( build_rc != 0 )); then
        printf 'FAIL: %s exited %s:\n%s\n' \
            "${CENTRIFUGE_BUILD}" "${build_rc}" "${build_output}" >&2
        return 1
    fi

    if [[ ! -s "${WORK_DIR}/idx.1.cf" || ! -s "${WORK_DIR}/idx.3.cf" ]]; then
        printf 'FAIL: index files were not created under %s\n' "${WORK_DIR}" >&2
        ls -la "${WORK_DIR}" >&2
        return 1
    fi

    inspect_output="$(cd "${WORK_DIR}" && "${CENTRIFUGE_INSPECT}" \
        --conversion-table idx 2>&1)"
    inspect_rc=$?
    if (( inspect_rc != 0 )); then
        printf 'FAIL: %s --conversion-table exited %s:\n%s\n' \
            "${CENTRIFUGE_INSPECT}" "${inspect_rc}" "${inspect_output}" >&2
        return 1
    fi
    if ! printf '%s\n' "${inspect_output}" \
        | awk -F '\t' '
            $1 == "refA" && $2 == "2" { a = 1 }
            $1 == "refB" && $2 == "3" { b = 1 }
            END { exit !(a && b) }'; then
        printf 'FAIL: conversion table in index is missing expected mappings:\n%s\n' \
            "${inspect_output}" >&2
        return 1
    fi

    classify_output="$(cd "${WORK_DIR}" && "${CENTRIFUGE}" \
        -f -x idx -U reads.fa \
        -S assignments.tsv --report-file report.tsv 2>&1)"
    classify_rc=$?
    if (( classify_rc != 0 )); then
        printf 'FAIL: %s classification exited %s:\n%s\n' \
            "${CENTRIFUGE}" "${classify_rc}" "${classify_output}" >&2
        return 1
    fi

    if [[ ! -s "${WORK_DIR}/assignments.tsv" ]]; then
        printf 'FAIL: classification produced no assignments file:\n%s\n' \
            "${classify_output}" >&2
        return 1
    fi
    if ! awk '
        $1 == "readA" && $2 == "refA" && $3 == "2" { a = 1 }
        $1 == "readB" && $2 == "refB" && $3 == "3" { b = 1 }
        END { exit !(a && b) }' "${WORK_DIR}/assignments.tsv"; then
        printf 'FAIL: classification assignments did not map reads to expected taxa:\n' >&2
        cat "${WORK_DIR}/assignments.tsv" >&2
        return 1
    fi
    if [[ ! -s "${WORK_DIR}/report.tsv" ]]; then
        printf 'FAIL: classification produced no report file:\n%s\n' \
            "${classify_output}" >&2
        return 1
    fi
    if ! awk '
        $2 == "2" { a = 1 }
        $2 == "3" { b = 1 }
        END { exit !(a && b) }' "${WORK_DIR}/report.tsv"; then
        printf 'FAIL: classification report is missing expected taxIDs:\n' >&2
        cat "${WORK_DIR}/report.tsv" >&2
        return 1
    fi

    printf 'PASS: built index, inspected conversion table, and classified reads to expected taxa\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_index_and_classify; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
