#!/bin/bash
# KunpengTest: version-evidence=upstream
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

EXAMPLE_FASTA="/opt/psipred/example/example.fasta"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local out_dir output rc reported_version

    if ! command -v runpsipred_single >/dev/null 2>&1; then
        printf 'FAIL: runpsipred_single not found in PATH\n' >&2
        return 1
    fi

    if [[ ! -r "${EXAMPLE_FASTA}" ]]; then
        printf 'FAIL: example FASTA missing: %s\n' "${EXAMPLE_FASTA}" >&2
        return 1
    fi

    out_dir="${WORK_DIR}/version"
    if ! mkdir -p "${out_dir}"; then
        printf 'FAIL: could not create version work directory\n' >&2
        return 1
    fi

    if output="$(cd "${out_dir}" && runpsipred_single "${EXAMPLE_FASTA}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: runpsipred_single exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -s "${out_dir}/example.ss2" ]]; then
        printf 'FAIL: prediction output missing: %s\n' "${out_dir}/example.ss2" >&2
        return 1
    fi

    reported_version="$(sed -n 's/^# PSIPRED VFORMAT (PSIPRED V\([0-9][0-9.]*\))$/\1/p' "${out_dir}/example.ss2")"
    if [[ -z "${reported_version}" ]]; then
        printf 'FAIL: could not read PSIPRED version from %s\n' "${out_dir}/example.ss2" >&2
        return 1
    fi

    if [[ "${reported_version}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${reported_version}" >&2
        return 1
    fi

    printf 'PASS: exact version reported by PSIPRED output: %s\n' "${reported_version}"
}

test_single_sequence_prediction() {
    local out_dir output rc seq aa pred conf ss2_count

    out_dir="${WORK_DIR}/core"
    if ! mkdir -p "${out_dir}"; then
        printf 'FAIL: could not create core work directory\n' >&2
        return 1
    fi

    if output="$(cd "${out_dir}" && runpsipred_single "${EXAMPLE_FASTA}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: runpsipred_single exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -s "${out_dir}/example.horiz" ]]; then
        printf 'FAIL: horizontal output missing: %s\n' "${out_dir}/example.horiz" >&2
        return 1
    fi
    if [[ ! -s "${out_dir}/example.ss2" ]]; then
        printf 'FAIL: ss2 output missing: %s\n' "${out_dir}/example.ss2" >&2
        return 1
    fi

    if ! grep -Fqx "# PSIPRED HFORMAT (PSIPRED V${EXPECTED_VERSION})" \
        "${out_dir}/example.horiz"; then
        printf 'FAIL: horizontal output header does not report version %s\n' \
            "${EXPECTED_VERSION}" >&2
        return 1
    fi

    seq="$(grep -v '^>' "${EXAMPLE_FASTA}" | tr -d '[:space:]')"
    if [[ -z "${seq}" ]]; then
        printf 'FAIL: could not read input sequence from %s\n' "${EXAMPLE_FASTA}" >&2
        return 1
    fi

    aa="$(grep '^  AA:' "${out_dir}/example.horiz" | sed 's/^  AA: //' | tr -d '[:space:]')"
    if [[ "${aa}" != "${seq}" ]]; then
        printf 'FAIL: predicted AA sequence mismatch: expected length=<%s> actual length=<%s>\n' \
            "${#seq}" "${#aa}" >&2
        return 1
    fi

    pred="$(grep '^Pred:' "${out_dir}/example.horiz" | sed 's/^Pred: //' | tr -d '[:space:]')"
    if [[ "${#pred}" -ne "${#seq}" ]]; then
        printf 'FAIL: prediction length mismatch: expected=<%s> actual=<%s>\n' \
            "${#seq}" "${#pred}" >&2
        return 1
    fi
    if [[ ! "${pred}" =~ ^[CHE]+$ ]]; then
        printf 'FAIL: prediction contains invalid secondary structure symbols\n' >&2
        return 1
    fi

    conf="$(grep '^Conf:' "${out_dir}/example.horiz" | sed 's/^Conf: //' | tr -d '[:space:]')"
    if [[ "${#conf}" -ne "${#seq}" ]]; then
        printf 'FAIL: confidence length mismatch: expected=<%s> actual=<%s>\n' \
            "${#seq}" "${#conf}" >&2
        return 1
    fi
    if [[ ! "${conf}" =~ ^[0-9]+$ ]]; then
        printf 'FAIL: confidence line contains non-digit characters\n' >&2
        return 1
    fi

    ss2_count="$(grep -Ec '^[[:space:]]*[0-9]+ [A-Z] [CHE] ' "${out_dir}/example.ss2")"
    if [[ "${ss2_count}" -ne "${#seq}" ]]; then
        printf 'FAIL: ss2 residue row count mismatch: expected=<%s> actual=<%s>\n' \
            "${#seq}" "${ss2_count}" >&2
        return 1
    fi

    printf 'PASS: single-sequence prediction produced %s residues with valid H/E/C prediction and .ss2 table\n' \
        "${#seq}"
}

main() {
    local failures=0

    if ! WORK_DIR="$(mktemp -d)"; then
        printf 'FAIL: could not create temporary directory\n' >&2
        return 1
    fi

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_single_sequence_prediction; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
