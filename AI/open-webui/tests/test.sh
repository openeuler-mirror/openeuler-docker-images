#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

SERVER_LOG="/tmp/open-webui-test-$$.log"
SERVER_PID=""

cleanup() {
    if [ -n "${SERVER_PID}" ] && kill -0 "${SERVER_PID}" 2>/dev/null; then
        kill "${SERVER_PID}" 2>/dev/null
        wait "${SERVER_PID}" 2>/dev/null
    fi
    pkill -f "[u]vicorn main:app" 2>/dev/null
    rm -f "${SERVER_LOG}"
}
trap cleanup EXIT

start_server() {
    export WEBUI_SECRET_KEY="${WEBUI_SECRET_KEY:-open-webui-test-secret}"
    cd /root/open-webui/backend || return 1
    nohup /root/open-webui/backend/start.sh >"${SERVER_LOG}" 2>&1 &
    SERVER_PID=$!
    local i
    for i in $(seq 1 60); do
        if curl -fsS --max-time 2 http://127.0.0.1:8080/api/config >/dev/null 2>&1; then
            return 0
        fi
        if ! kill -0 "${SERVER_PID}" 2>/dev/null; then
            cat "${SERVER_LOG}" >&2
            return 1
        fi
        sleep 2
    done
    cat "${SERVER_LOG}" >&2
    return 1
}

test_package_version() {
    local actual
    actual=$(python3 -c 'import json; print(json.load(open("/root/open-webui/package.json"))["version"])' 2>/dev/null)
    if [ "${actual}" = "${EXPECTED_VERSION}" ]; then
        echo "PASS: package.json version is ${actual}"
        return 0
    fi
    echo "FAIL: package.json version is '${actual}', expected '${EXPECTED_VERSION}'"
    return 1
}

test_server_startup() {
    if start_server; then
        echo "PASS: open-webui server started and /api/config is reachable"
        return 0
    fi
    echo "FAIL: open-webui server did not become ready"
    return 1
}

test_api_config_version() {
    local body
    body=$(curl -fsS --max-time 5 http://127.0.0.1:8080/api/config 2>/dev/null)
    if printf '%s' "${body}" | python3 -c 'import json,sys; d=json.load(sys.stdin); assert d.get("status") is True and d.get("name") == "Open WebUI" and d.get("version") == sys.argv[1]' "${EXPECTED_VERSION}" 2>/dev/null; then
        echo "PASS: /api/config reports version ${EXPECTED_VERSION}"
        return 0
    fi
    echo "FAIL: /api/config did not report expected version ${EXPECTED_VERSION}: ${body}"
    return 1
}

test_frontend_index() {
    local body
    body=$(curl -fsS --max-time 5 http://127.0.0.1:8080/ 2>/dev/null)
    if printf '%s' "${body}" | grep -q "data-sveltekit-preload-data"; then
        echo "PASS: frontend index page is served"
        return 0
    fi
    echo "FAIL: frontend index page is not served"
    return 1
}

test_signup_and_session() {
    local email="test-$(date +%s)-$$@example.com"
    local signup_body token session_body
    signup_body=$(curl -fsS --max-time 10 -X POST http://127.0.0.1:8080/api/v1/auths/signup \
        -H "Content-Type: application/json" \
        -d "{\"name\":\"Test User\",\"email\":\"${email}\",\"password\":\"Testpass123!\"}" 2>/dev/null)
    token=$(printf '%s' "${signup_body}" | python3 -c 'import json,sys; print(json.load(sys.stdin).get("token",""))' 2>/dev/null)
    if [ -z "${token}" ]; then
        echo "FAIL: signup did not return a token: ${signup_body}"
        return 1
    fi
    session_body=$(curl -fsS --max-time 5 http://127.0.0.1:8080/api/v1/auths/ -H "Authorization: Bearer ${token}" 2>/dev/null)
    if printf '%s' "${session_body}" | python3 -c 'import json,sys; d=json.load(sys.stdin); assert d.get("email") == sys.argv[1]' "${email}" 2>/dev/null; then
        echo "PASS: signup and authenticated session succeeded for ${email}"
        return 0
    fi
    echo "FAIL: authenticated session failed: ${session_body}"
    return 1
}

main() {
    local rc=0
    test_package_version || rc=1
    test_server_startup || rc=1
    test_api_config_version || rc=1
    test_frontend_index || rc=1
    test_signup_and_session || rc=1
    return "${rc}"
}

main "$@"
