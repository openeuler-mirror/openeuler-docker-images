#!/bin/bash

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

APP_BIN="catj"

test_version() {
    local out ver

    if ! command -v npm >/dev/null 2>&1; then
        printf 'FAIL: npm not found in PATH\n'
        return 1
    fi

    out="$(npm ls -g catj --depth=0 2>&1 || true)"
    ver="$(printf '%s\n' "${out}" | sed -n 's/.*catj@\([0-9][0-9.]*\).*/\1/p')"

    if [ -n "${ver}" ] && [ "${ver}" = "${EXPECTED_VERSION}" ]; then
        printf 'PASS: installed catj package version %s\n' "${ver}"
        return 0
    fi

    printf 'FAIL: expected catj@%s, got: %s\n' "${EXPECTED_VERSION}" \
        "$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-300)"
    return 1
}

test_core_function() {
    local out clean expected

    if ! command -v "${APP_BIN}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found in PATH: %s\n' "${APP_BIN}"
        return 1
    fi

    out="$(printf '%s\n' '{"name":"catj","count":3,"active":true,"tags":["a","b"]}' \
        | "${APP_BIN}" 2>&1 || true)"
    clean="$(printf '%s\n' "${out}" | sed "s/$(printf '\033')\\[[0-9;]*m//g")"
    expected="$(printf '%s\n' \
        '.name = "catj"' \
        '.count = 3' \
        '.active = true' \
        '.tags[0] = "a"' \
        '.tags[1] = "b"')"

    if [ "${clean}" = "${expected}" ]; then
        printf 'PASS: flat JSON formatting of object/array/scalar values\n'
        return 0
    fi

    printf 'FAIL: unexpected catj output: %s\n' \
        "$(printf '%s' "${clean}" | tr '\n' '|')"
    return 1
}

main() {
    local failures=0

    test_version || failures=$((failures + 1))
    test_core_function || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi

    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"
