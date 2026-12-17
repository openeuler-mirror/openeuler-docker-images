#!/bin/bash

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

IPYTHON_BIN="ipython"

test_version() {
    local output rc

    if ! command -v "${IPYTHON_BIN}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found in PATH: %s\n' "${IPYTHON_BIN}" >&2
        return 1
    fi

    if output="$("${IPYTHON_BIN}" --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: "%s --version" exited %s: %s\n' \
            "${IPYTHON_BIN}" "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact IPython version: %s\n' "${output}"
}

test_execute_code() {
    local output rc

    if output="$("${IPYTHON_BIN}" -c "print(6 * 7)" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: ipython -c exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "42" ]]; then
        printf 'FAIL: code execution mismatch: expected=<42> actual=<%s>\n' \
            "${output}" >&2
        return 1
    fi

    printf 'PASS: executes Python code via -c\n'
}

test_magic_execution() {
    local output rc

    if output="$("${IPYTHON_BIN}" -c "import os; print(get_ipython().run_line_magic('pwd', '') == os.getcwd())" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: ipython magic invocation exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "True" ]]; then
        printf 'FAIL: %%pwd magic result mismatch: expected=<True> actual=<%s>\n' \
            "${output}" >&2
        return 1
    fi

    printf 'PASS: runs IPython %%pwd line magic\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_execute_code; then
        failures=$((failures + 1))
    fi
    if ! test_magic_execution; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
