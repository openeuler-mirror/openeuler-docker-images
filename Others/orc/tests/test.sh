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

test_version() {
    local csv_file orc_file metadata actual expected pattern
    pattern='"software version": "[^"]* ([^"]*)"'
    csv_file="${WORK_DIR}/version.csv"
    orc_file="${WORK_DIR}/version.orc"
    printf '1,alpha,1.5\n' > "${csv_file}"

    if ! command -v csv-import >/dev/null 2>&1; then
        printf 'FAIL: binary not found: csv-import\n' >&2
        return 1
    fi
    if ! command -v orc-metadata >/dev/null 2>&1; then
        printf 'FAIL: binary not found: orc-metadata\n' >&2
        return 1
    fi

    if ! metadata="$(csv-import 'struct<id:bigint,name:string,score:double>' \
        "${csv_file}" "${orc_file}" 2>&1)"; then
        printf 'FAIL: csv-import failed: %s\n' "${metadata}" >&2
        return 1
    fi

    if ! metadata="$(orc-metadata "${orc_file}" 2>&1)"; then
        printf 'FAIL: orc-metadata failed: %s\n' "${metadata}" >&2
        return 1
    fi

    if [[ "${metadata}" =~ ${pattern} ]]; then
        actual="${BASH_REMATCH[1]}"
    else
        printf 'FAIL: software version not found in orc-metadata output:\n%s\n' \
            "${metadata}" >&2
        return 1
    fi

    expected="${EXPECTED_VERSION}"
    if [[ "${actual}" != "${expected}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${actual}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${actual}"
}

test_core_data_path() {
    local csv_file orc_file output metadata expected expected_projection
    csv_file="${WORK_DIR}/data.csv"
    orc_file="${WORK_DIR}/data.orc"

    if ! command -v csv-import >/dev/null 2>&1; then
        printf 'FAIL: binary not found: csv-import\n' >&2
        return 1
    fi
    if ! command -v orc-contents >/dev/null 2>&1; then
        printf 'FAIL: binary not found: orc-contents\n' >&2
        return 1
    fi
    if ! command -v orc-metadata >/dev/null 2>&1; then
        printf 'FAIL: binary not found: orc-metadata\n' >&2
        return 1
    fi

    printf '1,alice,1.5\n2,bob,2.5\n3,carol,3.5\n' > "${csv_file}"

    if ! output="$(csv-import 'struct<id:bigint,name:string,score:double>' \
        "${csv_file}" "${orc_file}" 2>&1)"; then
        printf 'FAIL: csv-import failed: %s\n' "${output}" >&2
        return 1
    fi

    if ! output="$(orc-contents "${orc_file}" 2>&1)"; then
        printf 'FAIL: orc-contents failed: %s\n' "${output}" >&2
        return 1
    fi

    expected="$(printf '%s\n' \
        '{"id": 1, "name": "alice", "score": 1.5}' \
        '{"id": 2, "name": "bob", "score": 2.5}' \
        '{"id": 3, "name": "carol", "score": 3.5}')"
    if [[ "${output}" != "${expected}" ]]; then
        printf 'FAIL: ORC contents mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${output}" >&2
        return 1
    fi

    if ! output="$(orc-contents --columns=1,2 "${orc_file}" 2>&1)"; then
        printf 'FAIL: orc-contents projection failed: %s\n' "${output}" >&2
        return 1
    fi

    expected_projection="$(printf '%s\n' \
        '{"name": "alice", "score": 1.5}' \
        '{"name": "bob", "score": 2.5}' \
        '{"name": "carol", "score": 3.5}')"
    if [[ "${output}" != "${expected_projection}" ]]; then
        printf 'FAIL: ORC projection mismatch: expected=<%s> actual=<%s>\n' \
            "${expected_projection}" "${output}" >&2
        return 1
    fi

    if ! metadata="$(orc-metadata "${orc_file}" 2>&1)"; then
        printf 'FAIL: orc-metadata failed: %s\n' "${metadata}" >&2
        return 1
    fi

    if [[ "${metadata}" != *'  "rows": 3,'* ]]; then
        printf 'FAIL: expected 3 rows in metadata:\n%s\n' "${metadata}" >&2
        return 1
    fi
    if [[ "${metadata}" != *'  "type": "struct<id:bigint,name:string,score:double>",'* ]]; then
        printf 'FAIL: expected schema type in metadata:\n%s\n' "${metadata}" >&2
        return 1
    fi

    printf 'PASS: CSV import, ORC contents, column projection and metadata verified\n'
}

main() {
    local failures=0

    if ! WORK_DIR="$(mktemp -d)"; then
        printf 'FAIL: unable to create temporary directory\n' >&2
        return 1
    fi

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_core_data_path; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
