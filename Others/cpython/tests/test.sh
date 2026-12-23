#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"
BINARY="python3"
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

    if output="$("${BINARY}" --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: version command exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    actual_version="${output#Python }"
    if [ "${actual_version}" != "${EXPECTED_VERSION}" ]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${output}"
}

test_core_function() {
    local output rc

    WORK_DIR="$(mktemp -d)"

    if output="$("${BINARY}" -c '
import os, sqlite3, sys

base = sys.argv[1]
assert sys.version_info[:3] == tuple(int(p) for p in sys.argv[2].split(".")), sys.version_info

data_file = os.path.join(base, "data.txt")
with open(data_file, "w", encoding="utf-8") as fh:
    fh.write("hello-openeuler")
with open(data_file, "r", encoding="utf-8") as fh:
    content = fh.read()

db_path = os.path.join(base, "app.db")
conn = sqlite3.connect(db_path)
conn.execute("CREATE TABLE items (id INTEGER PRIMARY KEY, name TEXT)")
conn.execute("INSERT INTO items (id, name) VALUES (42, ?)", (content,))
conn.commit()
row = conn.execute("SELECT id, name FROM items WHERE id = 42").fetchone()
conn.close()

print("sum=%d file=%s db=%d:%s" % (sum(range(101)), content, row[0], row[1]))
' "${WORK_DIR}" "${EXPECTED_VERSION}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: core python execution exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    local expected="sum=5050 file=hello-openeuler db=42:hello-openeuler"
    if [ "${output}" != "${expected}" ]; then
        printf 'FAIL: core result mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${output}" >&2
        return 1
    fi

    printf 'PASS: interpreter executes stdlib, file I/O and SQLite round-trip\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_core_function; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
