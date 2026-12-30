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

write_inputs() {
    local dir="$1"

    cat > "${dir}/ref.fa" <<'EOF'
>ref
ATGCTAGCTAGCGATCGATCGTTAGCGATCGATCGTAGCTAGCTAGGCATCGATCGATCGTACGATCGATCGTAGCTAGCTAGCATCGATCGATCGTAGCTAGCTAGCA
EOF
    cat > "${dir}/qry.fa" <<'EOF'
>qry
ATGCTAGCTAGCGATCGATCGTTAGCGATCGATCGTAGCTAGCTAGGCAACGATCGATCGTACGATCGATCGTAGCTAGCTAGCATCGATCGATCGTAGCTAGCTAGCA
EOF
}

ensure_workdir() {
    if [[ -z "${WORK_DIR}" ]]; then
        WORK_DIR="$(mktemp -d)" || return 1
    fi
    if [[ ! -s "${WORK_DIR}/ref.fa" || ! -s "${WORK_DIR}/qry.fa" ]]; then
        write_inputs "${WORK_DIR}" || return 1
    fi
}

test_version() {
    local output rc

    if ! command -v nucmer >/dev/null 2>&1; then
        printf 'FAIL: nucmer binary not found in PATH\n' >&2
        return 1
    fi

    if output="$(nucmer --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: nucmer --version exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact nucmer version: %s\n' "${output}"
}

test_nucmer_alignment_coordinates() {
    local output rc coords
    local s1 e1 s2 e2 len1 len2 pidy

    if ! ensure_workdir; then
        printf 'FAIL: unable to prepare temporary input files\n' >&2
        return 1
    fi

    if output="$(nucmer --maxmatch -p "${WORK_DIR}/align" \
        "${WORK_DIR}/ref.fa" "${WORK_DIR}/qry.fa" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: nucmer alignment exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -s "${WORK_DIR}/align.delta" ]]; then
        printf 'FAIL: nucmer did not produce align.delta\n' >&2
        return 1
    fi

    if coords="$(show-coords -THrcl "${WORK_DIR}/align.delta" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: show-coords exited %s: %s\n' "${rc}" "${coords}" >&2
        return 1
    fi

    IFS=$'\t' read -r s1 e1 s2 e2 len1 len2 pidy _ <<< "${coords}"
    if [[ "${s1}" != "1" || "${e1}" != "109" || "${s2}" != "1" || \
          "${e2}" != "109" || "${len1}" != "109" || "${len2}" != "109" || \
          "${pidy}" != "99.08" ]]; then
        printf 'FAIL: unexpected alignment coordinates/identity: %s\n' \
            "${coords}" >&2
        return 1
    fi

    printf 'PASS: nucmer alignment covers 1-109 at 99.08%% identity\n'
}

test_dnadiff_snp_report() {
    local output rc

    if ! ensure_workdir; then
        printf 'FAIL: unable to prepare temporary input files\n' >&2
        return 1
    fi

    if output="$(dnadiff -p "${WORK_DIR}/dd" \
        "${WORK_DIR}/ref.fa" "${WORK_DIR}/qry.fa" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: dnadiff exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -s "${WORK_DIR}/dd.report" || ! -s "${WORK_DIR}/dd.snps" ]]; then
        printf 'FAIL: dnadiff did not produce dd.report and dd.snps\n' >&2
        return 1
    fi

    if ! grep -Eq '^TotalSeqs[[:space:]]+1[[:space:]]+1$' "${WORK_DIR}/dd.report"; then
        printf 'FAIL: dnadiff report missing TotalSeqs 1 1\n' >&2
        return 1
    fi

    if ! grep -Eq '^AlignedBases[[:space:]]+109\(100\.0000%\)[[:space:]]+109\(100\.0000%\)$' \
        "${WORK_DIR}/dd.report"; then
        printf 'FAIL: dnadiff report missing full 109-base alignment\n' >&2
        return 1
    fi

    if ! grep -Eq '^TotalSNPs[[:space:]]+1[[:space:]]+1$' "${WORK_DIR}/dd.report"; then
        printf 'FAIL: dnadiff report did not count the single SNP\n' >&2
        return 1
    fi

    if ! grep -Eq '^50[[:space:]]+T[[:space:]]+A([[:space:]]|$)' \
        "${WORK_DIR}/dd.snps"; then
        printf 'FAIL: dnadiff did not report the expected T->A SNP at position 50\n' >&2
        return 1
    fi

    printf 'PASS: dnadiff reports full alignment and one SNP at position 50\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_nucmer_alignment_coordinates; then
        failures=$((failures + 1))
    fi
    if ! test_dnadiff_snp_report; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
