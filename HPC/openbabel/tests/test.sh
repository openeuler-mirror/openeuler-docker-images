#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

OBABEL="obabel"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local out rc line version

    if ! command -v "${OBABEL}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found in PATH: %s\n' "${OBABEL}" >&2
        return 1
    fi

    out="$("${OBABEL}" -V 2>&1)"
    rc=$?
    if [[ "${rc}" -ne 0 ]]; then
        printf 'FAIL: %s -V exited %s: %s\n' "${OBABEL}" "${rc}" "${out}" >&2
        return 1
    fi

    if [[ "${out}" == *$'\n'* ]]; then
        printf 'FAIL: unexpected multi-line output from %s -V: <%s>\n' \
            "${OBABEL}" "${out}" >&2
        return 1
    fi

    line="${out}"
    if [[ ! "${line}" =~ ^Open\ Babel\ ([^[:space:]]+)\ --\ .*\ --\ [0-9][0-9]:[0-9][0-9]:[0-9][0-9]$ ]]; then
        printf 'FAIL: unexpected version output format: <%s>\n' "${line}" >&2
        return 1
    fi

    version="${BASH_REMATCH[1]}"
    if [[ "${version}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${version}" >&2
        return 1
    fi

    printf 'PASS: exact Open Babel version: %s\n' "${version}"
}

test_smiles_sdf_roundtrip() {
    local sdf rc out line

    WORK_DIR="$(mktemp -d)"
    sdf="${WORK_DIR}/ethanol.sdf"

    "${OBABEL}" '-:CCO' -O "${sdf}" \
        >"${WORK_DIR}/to_sdf.out" 2>"${WORK_DIR}/to_sdf.err"
    rc=$?
    if [[ "${rc}" -ne 0 ]]; then
        printf 'FAIL: SMILES to SDF conversion exited %s\n' "${rc}" >&2
        if [[ -s "${WORK_DIR}/to_sdf.err" ]]; then
            sed -n '1,20p' "${WORK_DIR}/to_sdf.err" >&2
        fi
        return 1
    fi

    if [[ ! -s "${sdf}" ]]; then
        printf 'FAIL: SDF output file was not created or is empty: %s\n' "${sdf}" >&2
        return 1
    fi

    if ! grep -q 'V2000' "${sdf}"; then
        printf 'FAIL: SDF output does not contain an MDL V2000 structure\n' >&2
        sed -n '1,20p' "${sdf}" >&2
        return 1
    fi

    out="$("${OBABEL}" "${sdf}" -osmi 2>"${WORK_DIR}/from_sdf.err")"
    rc=$?
    if [[ "${rc}" -ne 0 ]]; then
        printf 'FAIL: SDF to SMILES conversion exited %s\n' "${rc}" >&2
        if [[ -s "${WORK_DIR}/from_sdf.err" ]]; then
            sed -n '1,20p' "${WORK_DIR}/from_sdf.err" >&2
        fi
        return 1
    fi

    line="${out%%$'\n'*}"
    line="${line%"${line##*[![:space:]]}"}"
    if [[ "${line}" != "CCO" ]]; then
        printf 'FAIL: round-trip SMILES mismatch: expected=<CCO> actual=<%s>\n' \
            "${line}" >&2
        return 1
    fi

    printf 'PASS: SMILES CCO -> SDF -> SMILES round trip preserved molecule\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_smiles_sdf_roundtrip; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
