#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

test_version() {
    local output actual

    if ! command -v node >/dev/null 2>&1; then
        printf 'FAIL: binary not found: node\n' >&2
        return 1
    fi

    if ! output="$(node --version 2>&1)"; then
        printf 'FAIL: node --version failed: %s\n' "${output}" >&2
        return 1
    fi

    actual="${output#v}"
    if [ "${actual}" != "${EXPECTED_VERSION}" ]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${output}"
}

test_core_function() {
    local output

    if ! output="$(node -e '
const fs = require("fs");
const os = require("os");
const path = require("path");

const dir = fs.mkdtempSync(path.join(os.tmpdir(), "node-"));
const file = path.join(dir, "data.txt");
fs.writeFileSync(file, "hello-openeuler");
const content = fs.readFileSync(file, "utf8");
const sum = Array.from({ length: 101 }, (_, i) => i).reduce((a, b) => a + b, 0);
fs.rmSync(dir, { recursive: true, force: true });
console.log(`sum=${sum} file=${content}`);
' 2>&1)"; then
        printf 'FAIL: core node execution failed: %s\n' "${output}" >&2
        return 1
    fi

    if [ "${output}" != "sum=5050 file=hello-openeuler" ]; then
        printf 'FAIL: core result mismatch: expected=<sum=5050 file=hello-openeuler> actual=<%s>\n' \
            "${output}" >&2
        return 1
    fi

    printf 'PASS: node executes JavaScript with file I/O\n'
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
