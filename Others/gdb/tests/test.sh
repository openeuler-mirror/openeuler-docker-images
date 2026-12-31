#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"
BINARY="gdb"

test_version() {
    local output rc version_line expected

    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${BINARY}" >&2
        return 1
    fi

    if output="$("${BINARY}" --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: --version exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    version_line="${output%%$'\n'*}"
    actual_version="${version_line#GNU gdb (GDB) }"
    if [[ "${actual_version}" != "${EXPECTED_VERSION}" ]] || \
        [[ "${version_line}" != "GNU gdb (GDB) ${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<GNU gdb (GDB) %s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${version_line}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${version_line}"
}

test_expression_evaluation() {
    local output rc expected='$1 = 42'

    if output="$("${BINARY}" --batch -ex 'print 6 * 7' 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: expression evaluation exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${expected}" ]]; then
        printf 'FAIL: expression result mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${output}" >&2
        return 1
    fi

    printf 'PASS: expression evaluation returned %s\n' "${expected}"
}

test_disassemble_binary() {
    local output rc gdb_path

    if ! gdb_path="$(command -v "${BINARY}")" || [[ ! -x "${gdb_path}" ]]; then
        printf 'FAIL: executable not found: %s\n' "${BINARY}" >&2
        return 1
    fi

    if output="$("${BINARY}" --batch -ex "file ${gdb_path}" \
        -ex 'disassemble main' 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: disassemble command exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != *"Dump of assembler code for function main"* ]]; then
        printf 'FAIL: expected disassembly of main not found: %s\n' \
            "${output}" >&2
        return 1
    fi

    printf 'PASS: disassembled main from %s\n' "${gdb_path}"
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_expression_evaluation; then
        failures=$((failures + 1))
    fi
    if ! test_disassemble_binary; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
