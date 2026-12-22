#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
        WORK_DIR=""
    fi
}
trap cleanup EXIT

test_version() {
    local output rc

    if output="$(metaeuk version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: "metaeuk version" exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact metaeuk version: %s\n' "${output}"
}

test_easy_predict() {
    local output rc

    WORK_DIR="$(mktemp -d)"

    cat > "${WORK_DIR}/proteins.faa" <<'EOF'
>test_protein
MKTAYIAKQRQISFVKSHFSRQLEERLGLIEVQAPILSRVGDGTQDNLSGAEKAVQVKVKALPDAQFEVVHSLAKWKRQTLGQHDFSAGEGLYTHMKALRPDEDRLSPLHSVYVDQWDWERVMGDGERQFSTLKSTVEAIWAGIKATEAAVSEEFGLAPFLPDQIHFVHSQELLSRYPDLDAKGRERAIAKDLGAVFLVGIGGKLSDGHRHDVRAP
EOF

    cat > "${WORK_DIR}/contigs.fna" <<'EOF'
>test_contig
ATGAAAACCGCTTATATTGCTAAACAGCGTCAGATTTCTTTTGTTAAATCTCATTTTTCTCGTCAGCTGGAAGAACGTCTGGGTCTGATTGAAGTTCAGGCTCCGATTCTGTCTCGTGTTGGTGATGGTACCCAGGATAATCTGTCTGGTGCTGAAAAAGCTGTTCAGGTTAAAGTTAAAGCTCTGCCGGATGCTCAGTTTGAAGTTGTTCATTCTCTGGCTAAATGGAAACGTCAGACCCTGGGTCAGCATGATTTTTCTGCTGGTGAAGGTCTGTATACCCATATGAAAGCTCTGCGTCCGGATGAAGATCGTCTGTCTCCGCTGCATTCTGTTTATGTTGATCAGTGGGATTGGGAACGTGTTATGGGTGATGGTGAACGTCAGTTTTCTACCCTGAAATCTACCGTTGAAGCTATTTGGGCTGGTATTAAAGCTACCGAAGCTGCTGTTTCTGAAGAATTTGGTCTGGCTCCGTTTCTGCCGGATCAGATTCATTTTGTTCATTCTCAGGAACTGCTGTCTCGTTATCCGGATCTGGATGCTAAAGGTCGTGAACGTGCTATTGCTAAAGATCTGGGTGCTGTTTTTCTGGTTGGTATTGGTGGTAAACTGTCTGATGGTCATCGTCATGATGTTCGTGCTCCGTAA
EOF

    if output="$(cd "${WORK_DIR}" && metaeuk easy-predict contigs.fna proteins.faa preds tmp --threads 2 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: metaeuk easy-predict exited %s:\n%s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -s "${WORK_DIR}/preds.fas" || ! -s "${WORK_DIR}/preds.gff" ]]; then
        printf 'FAIL: expected prediction outputs were not created\n' >&2
        return 1
    fi

    if ! grep -q '^>test_protein|test_contig|+|' "${WORK_DIR}/preds.fas"; then
        printf 'FAIL: predicted protein header is missing\n' >&2
        return 1
    fi

    if ! grep -q 'Target_ID=test_protein' "${WORK_DIR}/preds.gff"; then
        printf 'FAIL: GFF prediction is missing the target annotation\n' >&2
        return 1
    fi

    printf 'PASS: easy-predict produced protein and GFF predictions\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_easy_predict; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
