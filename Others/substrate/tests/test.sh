#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="kubectl-ate"

test_version() {
    local output rc line actual_token actual_version

    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${BINARY}" >&2
        return 1
    fi

    output="$("${BINARY}" --version 2>&1)"
    rc=$?
    if (( rc != 0 )); then
        printf 'FAIL: %s --version exited %s: %s\n' "${BINARY}" "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" == *$'\n'* ]]; then
        printf 'FAIL: %s --version returned unexpected multiline output: <%s>\n' "${BINARY}" "${output}" >&2
        return 1
    fi

    line="${output}"

    if [[ "${line}" != "kubectl-ate version v"*" commit="*" built="*" linux/"* ]]; then
        printf 'FAIL: unexpected version output format: <%s>\n' "${line}" >&2
        return 1
    fi

    actual_token="${line#kubectl-ate version }"
    actual_token="${actual_token%% *}"
    actual_version="${actual_token#v}"

    if [ "${actual_version}" != "${EXPECTED_VERSION}" ] && [ "v${actual_version}" != "${EXPECTED_VERSION}" ]; then
        printf 'FAIL: expected kubectl-ate version %s, got <%s>\n' "${EXPECTED_VERSION}" "${actual_token}" >&2
        return 1
    fi

    printf 'PASS: kubectl-ate reports exact version %s\n' "${actual_token}"
}

test_get_scope_validation() {
    local output rc

    output="$("${BINARY}" get actors 2>&1)"
    rc=$?
    if (( rc == 0 )); then
        printf 'FAIL: get actors without atespace unexpectedly succeeded: %s\n' "${output}" >&2
        return 1
    fi
    if [[ "${output}" != *"Error: -a/--atespace <name> or -A/--all-atespaces is required"* ]]; then
        printf 'FAIL: get actors without atespace missing expected error, rc=%s output=<%s>\n' "${rc}" "${output}" >&2
        return 1
    fi

    output="$("${BINARY}" get actors --atespace demo --all-atespaces 2>&1)"
    rc=$?
    if (( rc == 0 )); then
        printf 'FAIL: get actors with conflicting scopes unexpectedly succeeded: %s\n' "${output}" >&2
        return 1
    fi
    if [[ "${output}" != *"Error: -a/--atespace and -A/--all-atespaces are mutually exclusive"* ]]; then
        printf 'FAIL: get actors with conflicting scopes missing expected error, rc=%s output=<%s>\n' "${rc}" "${output}" >&2
        return 1
    fi

    output="$("${BINARY}" get actor demo-actor 2>&1)"
    rc=$?
    if (( rc == 0 )); then
        printf 'FAIL: get actor by name without atespace unexpectedly succeeded: %s\n' "${output}" >&2
        return 1
    fi
    if [[ "${output}" != *"Error: -a/--atespace is required when getting actors by name"* ]]; then
        printf 'FAIL: get actor without atespace missing expected error, rc=%s output=<%s>\n' "${rc}" "${output}" >&2
        return 1
    fi

    printf 'PASS: get actors/actor enforces atespace scoping before connecting\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_get_scope_validation; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
