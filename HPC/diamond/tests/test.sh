#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="diamond"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local output rc actual_version

    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${BINARY}" >&2
        return 1
    fi

    if output="$("${BINARY}" version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: version command exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    actual_version="${output#diamond version }"
    if [[ "${actual_version}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${output}"
}

test_database_and_alignment() {
    local seq proteins queries out qseqid sseqid pident alen rc
    seq="MKTAYIAKQRQISFVKSHFSRQLEERLGLIEVQAPILSRVGDGTQDNLSGAEKAVQVKVKALPDAQFEVVHSLAKWKRQTLGQHDF"
    WORK_DIR="$(mktemp -d)"
    proteins="${WORK_DIR}/proteins.fasta"
    queries="${WORK_DIR}/queries.fasta"
    out="${WORK_DIR}/matches.tsv"

    printf '>target_protein_1\n%s\n' "${seq}" > "${proteins}"
    printf '>query_protein_1\n%s\n' "${seq}" > "${queries}"

    if "${BINARY}" makedb --in "${proteins}" -d "${WORK_DIR}/mydb" --quiet -p 1 \
        >/dev/null 2>"${WORK_DIR}/makedb.err"; then
        :
    else
        rc=$?
        printf 'FAIL: makedb exited %s: %s\n' \
            "${rc}" "$(cat "${WORK_DIR}/makedb.err")" >&2
        return 1
    fi

    if [[ ! -s "${WORK_DIR}/mydb.dmnd" ]]; then
        printf 'FAIL: expected non-empty DIAMOND database: %s\n' \
            "${WORK_DIR}/mydb.dmnd" >&2
        return 1
    fi

    if "${BINARY}" blastp -d "${WORK_DIR}/mydb.dmnd" -q "${queries}" \
        -o "${out}" --outfmt 6 qseqid sseqid pident length \
        --masking none --evalue 0.001 -p 1 --quiet \
        >/dev/null 2>"${WORK_DIR}/blastp.err"; then
        :
    else
        rc=$?
        printf 'FAIL: blastp exited %s: %s\n' \
            "${rc}" "$(cat "${WORK_DIR}/blastp.err")" >&2
        return 1
    fi

    if [[ ! -s "${out}" ]]; then
        printf 'FAIL: blastp produced no alignment output\n' >&2
        return 1
    fi

    if ! IFS=$'\t' read -r qseqid sseqid pident alen < "${out}"; then
        printf 'FAIL: could not parse alignment output: %s\n' \
            "$(cat "${out}")" >&2
        return 1
    fi

    if [[ "${qseqid}" != "query_protein_1" || "${sseqid}" != "target_protein_1" ]]; then
        printf 'FAIL: unexpected alignment IDs: qseqid=<%s> sseqid=<%s>\n' \
            "${qseqid}" "${sseqid}" >&2
        return 1
    fi

    if [[ "${pident%.*}" != "100" ]]; then
        printf 'FAIL: expected 100%% identity, got pident=<%s>\n' "${pident}" >&2
        return 1
    fi

    if [[ "${alen}" != "86" ]]; then
        printf 'FAIL: expected alignment length 86, got=<%s>\n' "${alen}" >&2
        return 1
    fi

    printf 'PASS: makedb built database and blastp reported 100%% identity over 86 residues\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_database_and_alignment; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
