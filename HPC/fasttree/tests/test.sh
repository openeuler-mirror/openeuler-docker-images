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

extract_version() {
    local binary="$1"
    local output rc

    if ! command -v "${binary}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${binary}" >&2
        return 1
    fi

    if output="$("${binary}" -help 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: %s -help exited %s: %s\n' "${binary}" "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" =~ ^FastTree[[:space:]]+([0-9]+\.[0-9]+\.[0-9]+)([[:space:]]|$) ]]; then
        printf '%s\n' "${BASH_REMATCH[1]}"
        return 0
    fi

    printf 'FAIL: %s -help did not report a FastTree version: %s\n' \
        "${binary}" "${output}" >&2
    return 1
}

test_version() {
    local binary version

    for binary in FastTree FastTreeMP; do
        if ! version="$(extract_version "${binary}")"; then
            return 1
        fi
        if [[ "${version}" != "${EXPECTED_VERSION}" ]]; then
            printf 'FAIL: %s version mismatch: expected=<%s> actual=<%s>\n' \
                "${binary}" "${EXPECTED_VERSION}" "${version}" >&2
            return 1
        fi
        printf 'PASS: %s reports exact version %s\n' "${binary}" "${version}"
    done
}

validate_newick() {
    local binary="$1"
    local tree="$2"
    local name first_char last_char

    first_char="${tree:0:1}"
    last_char="${tree: -1}"
    if [[ "${first_char}" != "(" || "${last_char}" != ";" ]]; then
        printf 'FAIL: %s output is not a Newick tree: %s\n' "${binary}" "${tree}" >&2
        return 1
    fi
    if [[ ! "${tree}" =~ [0-9]+\.[0-9]+ ]]; then
        printf 'FAIL: %s output lacks numeric branch lengths: %s\n' "${binary}" "${tree}" >&2
        return 1
    fi
    for name in A B C D; do
        if [[ "${tree}" != *"(${name}:"* && "${tree}" != *",${name}:"* ]]; then
            printf 'FAIL: %s output is missing taxon %s: %s\n' "${binary}" "${name}" "${tree}" >&2
            return 1
        fi
    done
    return 0
}

test_core_tree_inference() {
    local binary output rc alignment

    WORK_DIR="$(mktemp -d)"
    alignment="${WORK_DIR}/nucleotide_alignment.fasta"
    printf '>A\nACGTACGTACGTACGTACGT\n>B\nACGTACGTACGTACGTACGA\n>C\nTGCATGCATGCATGCATGCA\n>D\nTGCATGCATGCATGCATGCG\n' > "${alignment}"

    for binary in FastTree FastTreeMP; do
        if output="$(OMP_NUM_THREADS=1 "${binary}" -nt -quiet "${alignment}" 2>"${WORK_DIR}/${binary}.err")"; then
            :
        else
            rc=$?
            printf 'FAIL: %s tree inference exited %s: %s\n' \
                "${binary}" "${rc}" "$(cat "${WORK_DIR}/${binary}.err")" >&2
            return 1
        fi
        if ! validate_newick "${binary}" "${output}"; then
            return 1
        fi
        printf 'PASS: %s inferred nucleotide Newick tree %s\n' "${binary}" "${output}"
    done
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_core_tree_inference; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
