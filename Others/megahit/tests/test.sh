#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="megahit"
TEST_DATA_DIR="/usr/local/share/megahit/test_data"
WORK_DIR=""

EXPECTED_APP_VERSION="${EXPECTED_VERSION}"
case "${EXPECTED_VERSION}" in
    1.2.10)
        EXPECTED_APP_VERSION="r20261126"
        ;;
esac

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local output rc

    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${BINARY}" >&2
        return 1
    fi

    if output="$("${BINARY}" --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: %s --version exited %s: %s\n' \
            "${BINARY}" "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "MEGAHIT ${EXPECTED_APP_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<MEGAHIT %s> actual=<%s>\n' \
            "${EXPECTED_APP_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${output}"
}

validate_contigs() {
    local file="$1"
    local header sequence expected_len
    local headers=0 bases=0
    local header_re='^>k21_[0-9]+ flag=[0-9]+ multi=[0-9.]+ len=([0-9]+)$'

    while IFS= read -r header; do
        if [[ ! "${header}" =~ ${header_re} ]]; then
            printf 'FAIL: unexpected contig header: <%s>\n' "${header}" >&2
            return 1
        fi
        expected_len="${BASH_REMATCH[1]}"

        if ! IFS= read -r sequence; then
            printf 'FAIL: missing sequence for contig: <%s>\n' "${header}" >&2
            return 1
        fi

        if (( ${#sequence} != expected_len )); then
            printf 'FAIL: contig length mismatch: header=<%s> declared=%s actual=%s\n' \
                "${header}" "${expected_len}" "${#sequence}" >&2
            return 1
        fi

        headers=$((headers + 1))
        bases=$((bases + ${#sequence}))
    done < "${file}"

    if (( headers < 1 || bases < 1 )); then
        printf 'FAIL: no assembled contigs found in %s\n' "${file}" >&2
        return 1
    fi

    printf 'PASS: assembled %s contigs totaling %s bases\n' "${headers}" "${bases}"
}

test_assembly() {
    local output rc out file

    for file in r3_1.fa r3_2.fa; do
        if [[ ! -s "${TEST_DATA_DIR}/${file}" ]]; then
            printf 'FAIL: bundled test data missing: %s\n' \
                "${TEST_DATA_DIR}/${file}" >&2
            return 1
        fi
    done

    WORK_DIR="$(mktemp -d /tmp/megahit-test.XXXXXX)"
    out="${WORK_DIR}/out"

    if output="$("${BINARY}" \
            -1 "${TEST_DATA_DIR}/r3_1.fa" \
            -2 "${TEST_DATA_DIR}/r3_2.fa" \
            -o "${out}" \
            --k-list 21 \
            --min-count 1 \
            --min-contig-len 1 \
            -t 1 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: assembly exited %s\n%s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -f "${out}/done" ]]; then
        printf 'FAIL: assembly did not create completion marker: %s\n%s\n' \
            "${out}/done" "${output}" >&2
        return 1
    fi

    if [[ ! -s "${out}/final.contigs.fa" ]]; then
        printf 'FAIL: final contigs missing or empty: %s\n%s\n' \
            "${out}/final.contigs.fa" "${output}" >&2
        return 1
    fi

    validate_contigs "${out}/final.contigs.fa"
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_assembly; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
