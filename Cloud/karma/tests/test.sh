#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

APP_NAME="karma"
KARMA_PID=""
TEST_TMPDIR=""

cleanup() {
    if [ -n "${KARMA_PID}" ] && kill -0 "${KARMA_PID}" 2>/dev/null; then
        kill "${KARMA_PID}" 2>/dev/null || true
        wait "${KARMA_PID}" 2>/dev/null || true
    fi
    if [ -n "${TEST_TMPDIR}" ] && [ -d "${TEST_TMPDIR}" ]; then
        rm -rf "${TEST_TMPDIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local out version
    out="$(karma --version 2>&1)"
    version="${out#v}"
    if [ "${version}" = "${EXPECTED_VERSION}" ]; then
        printf 'PASS: %s reports version %s\n' "${APP_NAME}" "${EXPECTED_VERSION}"
        return 0
    fi
    printf 'FAIL: expected %s version %s, got: %s\n' "${APP_NAME}" "${EXPECTED_VERSION}" "${out}"
    return 1
}

test_http_service() {
    local port=8080 i code body
    TEST_TMPDIR="$(mktemp -d)"
    karma --listen.address 127.0.0.1 --listen.port "${port}" >"${TEST_TMPDIR}/karma.log" 2>&1 &
    KARMA_PID=$!
    code=""
    for i in $(seq 1 40); do
        if ! kill -0 "${KARMA_PID}" 2>/dev/null; then
            printf 'FAIL: %s exited before becoming ready\n' "${APP_NAME}"
            return 1
        fi
        code="$(curl -sS -o "${TEST_TMPDIR}/health.body" -w '%{http_code}' "http://127.0.0.1:${port}/health" 2>/dev/null || true)"
        if [ "${code}" = "200" ]; then
            break
        fi
        sleep 0.5
    done
    if [ "${code}" != "200" ]; then
        printf 'FAIL: %s health endpoint did not become ready\n' "${APP_NAME}"
        return 1
    fi
    if ! grep -q 'Pong' "${TEST_TMPDIR}/health.body"; then
        printf 'FAIL: %s health endpoint did not return Pong\n' "${APP_NAME}"
        return 1
    fi
    body="$(curl -fsS "http://127.0.0.1:${port}/" 2>/dev/null || true)"
    case "${body}" in
        *"<title>karma</title>"*)
            printf 'PASS: %s serves /health (Pong) and the karma UI on port %s\n' "${APP_NAME}" "${port}"
            return 0
            ;;
    esac
    printf 'FAIL: %s root endpoint did not return the karma UI\n' "${APP_NAME}"
    return 1
}

main() {
    local failures=0
    test_version || failures=$((failures + 1))
    test_http_service || failures=$((failures + 1))
    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"
