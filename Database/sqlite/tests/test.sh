#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="sqlite3"
WORK_DIR=""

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

    if output="$("${BINARY}" :memory: "SELECT sqlite_version();" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: sqlite_version query exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact sqlite_version: %s\n' "${output}"
}

test_sql_roundtrip() {
    local db output rc expected

    WORK_DIR="$(mktemp -d)" || {
        printf 'FAIL: cannot create temporary directory\n' >&2
        return 1
    }
    db="${WORK_DIR}/roundtrip.db"

    if output="$("${BINARY}" "${db}" \
        "CREATE TABLE items(id INTEGER PRIMARY KEY, name TEXT NOT NULL); INSERT INTO items(name) VALUES ('alpha'),('beta'); SELECT count(*) FROM items; SELECT name FROM items ORDER BY id;" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: sqlite3 write/read command exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    expected="2
alpha
beta"
    if [[ "${output}" != "${expected}" ]]; then
        printf 'FAIL: write/read output mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${output}" >&2
        return 1
    fi

    if [[ ! -s "${db}" ]]; then
        printf 'FAIL: database file was not created: %s\n' "${db}" >&2
        return 1
    fi

    if output="$("${BINARY}" "${db}" "SELECT name FROM items WHERE id=2;" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: sqlite3 reopen query exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "beta" ]]; then
        printf 'FAIL: reopened database query mismatch: expected=<beta> actual=<%s>\n' \
            "${output}" >&2
        return 1
    fi

    printf 'PASS: SQL write and read-back across connections\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_sql_roundtrip; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
