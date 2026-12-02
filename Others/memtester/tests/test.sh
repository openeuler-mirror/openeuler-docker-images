#!/bin/bash

# KunpengTest functional test for memtester.
#
# CI runs this file inside the image under test with --entrypoint bash and the
# script directory mounted read-only at /tmp/eptest. Injected env vars:
# EXPECTED_VERSION (image version dir name), DOCKER_NAMESPACE, DOCKER_PACKAGE,
# DOCKER_TAG, DOCKER_IMAGE.
#
# memtester is a batch CLI: `memtester <size>[B|K|M|G] [loops]` runs a bounded
# set of RAM tests and exits. Its startup banner prints the true compiled
# version ("memtester version X.Y.Z (NN-bit)"), used here for the exact
# version assertion, and the full output documents a completed, passing run.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

APP_BIN=""
MEMTESTER_OUTPUT=""
MEMTESTER_RC=0

find_memtester() {
    local p
    APP_BIN="$(command -v memtester 2>/dev/null || true)"
    if [ -n "${APP_BIN}" ]; then
        return 0
    fi
    for p in /usr/local/bin/memtester /usr/bin/memtester /bin/memtester; do
        if [ -x "${p}" ]; then
            APP_BIN="${p}"
            return 0
        fi
    done
    return 1
}

run_memtester_once() {
    local rc=0
    MEMTESTER_OUTPUT="$("${APP_BIN}" 4M 1 2>&1)" || rc=$?
    MEMTESTER_RC="${rc}"
}

version_banner() {
    printf '%s\n' "${MEMTESTER_OUTPUT}" | grep 'memtester version' | head -n 1
}

test_version() {
    local line reported
    line="$(version_banner)"
    if [[ "${line}" =~ memtester[[:space:]]+version[[:space:]]+([0-9]+([.][0-9]+)+) ]]; then
        reported="${BASH_REMATCH[1]}"
    else
        printf 'FAIL: cannot parse memtester version (banner=%s)\n' \
            "$(printf '%s' "${line}" | tr '\n' ' ' | cut -c1-120)"
        return 1
    fi
    if [ "${reported}" != "${EXPECTED_VERSION}" ]; then
        printf 'FAIL: version mismatch expected=%s actual=%s\n' \
            "${EXPECTED_VERSION}" "${reported}"
        return 1
    fi
    printf 'PASS: exact memtester version %s\n' "${reported}"
    return 0
}

test_memory_check() {
    if [ "${MEMTESTER_RC}" -ne 0 ]; then
        printf 'FAIL: memtester 4M 1 exited with status %s\n' "${MEMTESTER_RC}"
        return 1
    fi
    if ! printf '%s\n' "${MEMTESTER_OUTPUT}" | grep -q 'Stuck Address'; then
        printf 'FAIL: memtester did not execute its memory test suite\n'
        return 1
    fi
    if printf '%s\n' "${MEMTESTER_OUTPUT}" | grep -q 'FAILURE'; then
        printf 'FAIL: memtester reported a memory test failure\n'
        return 1
    fi
    if ! printf '%s\n' "${MEMTESTER_OUTPUT}" | grep -q 'Done\.'; then
        printf 'FAIL: memtester completed without Done marker\n'
        return 1
    fi
    printf 'PASS: memtester 4MB/1-loop memory test finished ok\n'
    return 0
}

main() {
    local failures=0
    if ! find_memtester; then
        printf 'FATAL: memtester binary not found\n'
        return 1
    fi
    run_memtester_once
    test_version || failures=$((failures + 1))
    test_memory_check || failures=$((failures + 1))
    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"