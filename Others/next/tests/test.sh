#!/bin/bash

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

APP_NAME="next"

find_bin() {
    local name="$1" p
    command -v "${name}" 2>/dev/null && return 0
    for p in /usr/local/bin/"${name}" /usr/bin/"${name}" \
             /usr/local/lib/node_modules/.bin/"${name}" \
             /usr/lib/node_modules/.bin/"${name}"; do
        if [ -x "${p}" ]; then
            printf '%s\n' "${p}"
            return 0
        fi
    done
    return 1
}

test_version() {
    local bin out reported
    bin="$(find_bin "next")" || {
        printf 'FAIL: %s binary not found\n' "${APP_NAME}"
        return 1
    }
    out="$("${bin}" --version 2>&1 || true)"
    if [[ "${out}" =~ Next\.js\ v([0-9]+\.[0-9]+\.[0-9]+) ]]; then
        reported="${BASH_REMATCH[1]}"
    else
        printf 'FAIL: unexpected %s --version output: %s\n' "${APP_NAME}" \
            "$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-200)"
        return 1
    fi
    if [ "${reported}" = "${EXPECTED_VERSION}" ]; then
        printf 'PASS: exact %s version %s\n' "${APP_NAME}" "${reported}"
        return 0
    fi
    printf 'FAIL: expected %s version %s, got %s\n' \
        "${APP_NAME}" "${EXPECTED_VERSION}" "${reported}"
    return 1
}

test_cli_function() {
    local bin out
    bin="$(find_bin "next")" || {
        printf 'FAIL: %s binary not found\n' "${APP_NAME}"
        return 1
    }
    out="$("${bin}" telemetry status 2>&1 || true)"
    if [[ "${out}" == *"Status:"* ]]; then
        printf 'PASS: %s telemetry status reports telemetry state\n' "${APP_NAME}"
        return 0
    fi
    printf 'FAIL: %s telemetry status produced no status line: %s\n' "${APP_NAME}" \
        "$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-200)"
    return 1
}

main() {
    local failures=0
    test_version || failures=$((failures + 1))
    test_cli_function || failures=$((failures + 1))
    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"
