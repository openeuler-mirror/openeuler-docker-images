#!/bin/bash
# KunpengTest: version-evidence=upstream
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

APP_DIR="/home/user/svelte"
APP_PORT="5173"
BASE_URL="http://127.0.0.1:${APP_PORT}"
SERVER_PID=""
SERVER_LOG=""

cleanup() {
    if [ -n "${SERVER_PID}" ]; then
        kill "${SERVER_PID}" 2>/dev/null
        wait "${SERVER_PID}" 2>/dev/null
        SERVER_PID=""
    fi
    if [ -n "${SERVER_LOG}" ]; then
        rm -f "${SERVER_LOG}"
        SERVER_LOG=""
    fi
}
trap cleanup EXIT

start_app() {
    if [ -n "${SERVER_PID}" ] && kill -0 "${SERVER_PID}" 2>/dev/null; then
        return 0
    fi
    SERVER_LOG="$(mktemp "${TMPDIR:-/tmp}/searchqna-ui-server.XXXXXX")" || return 1
    (cd "${APP_DIR}" && exec npm run preview -- --port "${APP_PORT}" --host 0.0.0.0) >"${SERVER_LOG}" 2>&1 &
    SERVER_PID=$!
    return 0
}

wait_ready() {
    local tries="${1:-60}" i=0
    while [ "${i}" -lt "${tries}" ]; do
        if ! kill -0 "${SERVER_PID}" 2>/dev/null; then
            printf 'FAIL: searchqna-ui process exited before becoming ready\n' >&2
            tail -n 40 "${SERVER_LOG}" >&2
            return 1
        fi
        if node -e "fetch('${BASE_URL}/').then(r=>process.exit(r.ok?0:1)).catch(()=>process.exit(1))" >/dev/null 2>&1; then
            return 0
        fi
        i=$((i + 1))
        sleep 1
    done
    printf 'FAIL: searchqna-ui did not become ready within %ss\n' "${tries}" >&2
    tail -n 40 "${SERVER_LOG}" >&2
    return 1
}

test_app_package() {
    local name version
    if [ ! -f "${APP_DIR}/package.json" ]; then
        printf 'FAIL: package.json not found in %s\n' "${APP_DIR}" >&2
        return 1
    fi
    name="$(node -p "require('${APP_DIR}/package.json').name" 2>/dev/null)"
    version="$(node -p "require('${APP_DIR}/package.json').version" 2>/dev/null)"
    if [ "${name}" != "search-qna" ]; then
        printf 'FAIL: expected package name <search-qna>, got <%s>\n' "${name}" >&2
        return 1
    fi
    if [ -z "${version}" ]; then
        printf 'FAIL: package version is empty\n' >&2
        return 1
    fi
    printf 'PASS: application package metadata is %s %s (image version %s)\n' \
        "${name}" "${version}" "${EXPECTED_VERSION}"
    return 0
}

test_http_root() {
    local body
    if ! start_app; then
        printf 'FAIL: could not start searchqna-ui service\n' >&2
        return 1
    fi
    if ! wait_ready 60; then
        return 1
    fi
    if ! body="$(node -e "fetch('${BASE_URL}/').then(async r=>{if(!r.ok)process.exit(1);process.stdout.write(await r.text())}).catch(()=>process.exit(1))" 2>&1)"; then
        printf 'FAIL: GET / failed: %s\n' "${body}" >&2
        return 1
    fi
    if ! printf '%s' "${body}" | grep -q 'Web Search Chatbot'; then
        printf 'FAIL: GET / did not return the SearchQnA UI page\n' >&2
        return 1
    fi
    if ! printf '%s' "${body}" | grep -q 'data-testid="chat-input"'; then
        printf 'FAIL: GET / did not render the chat input element\n' >&2
        return 1
    fi
    printf 'PASS: GET / returns the rendered SearchQnA UI page\n'
    return 0
}

test_static_asset() {
    if ! start_app; then
        printf 'FAIL: could not start searchqna-ui service\n' >&2
        return 1
    fi
    if ! wait_ready 60; then
        return 1
    fi
    if ! node -e "fetch('${BASE_URL}/favicon.png').then(async r=>{const b=Buffer.from(await r.arrayBuffer());if(!r.ok||b.length<8||b[0]!==0x89||b[1]!==0x50||b[2]!==0x4e||b[3]!==0x47)process.exit(1)}).catch(()=>process.exit(1))"; then
        printf 'FAIL: GET /favicon.png did not return a valid PNG asset\n' >&2
        return 1
    fi
    printf 'PASS: GET /favicon.png returns a valid static PNG asset\n'
    return 0
}

main() {
    local failures=0
    if ! test_app_package; then
        failures=$((failures + 1))
    fi
    if ! test_http_root; then
        failures=$((failures + 1))
    fi
    if ! test_static_asset; then
        failures=$((failures + 1))
    fi
    if [ "${failures}" -gt 0 ]; then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
        return 1
    fi
    printf 'ALL_TESTS_PASSED\n'
    return 0
}

main "$@"
