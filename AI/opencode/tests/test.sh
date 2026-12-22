#!/bin/bash
# KunpengTest functional test for the opencode image.
# The image ships the standalone opencode binary at /usr/local/bin/opencode
# (installed from the upstream v${VERSION} release tarball).

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

APP_NAME="opencode"
WORKDIR=""
SERVER_PID=""
BASE_URL=""
SERVER_PASSWORD=""

cleanup() {
    if [ -n "${SERVER_PID}" ]; then
        kill "${SERVER_PID}" 2>/dev/null || :
        wait "${SERVER_PID}" 2>/dev/null || :
        SERVER_PID=""
    fi
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local out=""

    if ! command -v "${APP_NAME}" >/dev/null 2>&1; then
        printf 'FAIL: %s binary not found in PATH\n' "${APP_NAME}"
        return 1
    fi

    if ! out="$("${APP_NAME}" --version 2>&1)"; then
        printf 'FAIL: %s --version exited with an error: %s\n' "${APP_NAME}" "${out}"
        return 1
    fi
    out="${out#"${out%%[![:space:]]*}"}"
    out="${out%"${out##*[![:space:]]}"}"

    if [ "${out}" = "opencode v${EXPECTED_VERSION}" ]; then
        printf 'PASS: opencode --version reports exact version opencode v%s\n' "${EXPECTED_VERSION}"
        return 0
    fi
    printf 'FAIL: expected "opencode v%s", got "%s"\n' "${EXPECTED_VERSION}" "${out}"
    return 1
}

test_serve_session_api() {
    local server_log create_body get_body delete_body after_body
    local session_id="" code="" i=0
    local home_dir="${WORKDIR}/home"

    mkdir -p "${home_dir}" "${WORKDIR}/work"
    server_log="${WORKDIR}/serve.log"

    (
        cd "${WORKDIR}/work" || :
        exec env \
            HOME="${home_dir}" \
            XDG_CONFIG_HOME="${WORKDIR}/config" \
            XDG_DATA_HOME="${WORKDIR}/data" \
            XDG_CACHE_HOME="${WORKDIR}/cache" \
            XDG_STATE_HOME="${WORKDIR}/state" \
            OPENCODE_DISABLE_MODELS_FETCH=1 \
            "${APP_NAME}" serve --hostname 127.0.0.1 --port 0
    ) >"${server_log}" 2>&1 &
    SERVER_PID=$!

    while [ "${i}" -lt 30 ]; do
        i=$((i + 1))
        BASE_URL="$(sed -n 's/^server listening on //p' "${server_log}" 2>/dev/null | head -n 1)"
        SERVER_PASSWORD="$(sed -n 's/^server password //p' "${server_log}" 2>/dev/null | head -n 1)"
        if [ -n "${BASE_URL}" ] && [ -n "${SERVER_PASSWORD}" ]; then
            break
        fi
        if ! kill -0 "${SERVER_PID}" 2>/dev/null; then
            printf 'FAIL: %s serve exited before reporting its listening URL and password\n' "${APP_NAME}"
            SERVER_PID=""
            return 1
        fi
        sleep 1
    done

    if [ -z "${BASE_URL}" ] || [ -z "${SERVER_PASSWORD}" ]; then
        printf 'FAIL: %s serve did not report its listening URL and password within 30s\n' "${APP_NAME}"
        return 1
    fi

    create_body="${WORKDIR}/session-create.json"
    if ! code="$(curl -sS --max-time 10 -u "opencode:${SERVER_PASSWORD}" \
        -o "${create_body}" -w '%{http_code}' \
        -H 'content-type: application/json' -X POST \
        -d '{"title":"kunpengtest-session"}' \
        "${BASE_URL}/api/session" 2>/dev/null)"; then
        code="000"
    fi
    if [ "${code}" != "200" ]; then
        printf 'FAIL: POST /api/session returned HTTP %s\n' "${code}"
        return 1
    fi

    session_id="$(grep -o '"id":"[^"]*"' "${create_body}" 2>/dev/null | head -n 1 | cut -d'"' -f4)"
    if [ -z "${session_id}" ]; then
        printf 'FAIL: POST /api/session response did not contain a session id\n'
        return 1
    fi

    get_body="${WORKDIR}/session-get.json"
    if ! code="$(curl -sS --max-time 10 -u "opencode:${SERVER_PASSWORD}" \
        -o "${get_body}" -w '%{http_code}' \
        "${BASE_URL}/api/session/${session_id}" 2>/dev/null)"; then
        code="000"
    fi
    if [ "${code}" != "200" ]; then
        printf 'FAIL: GET /api/session/%s returned HTTP %s\n' "${session_id}" "${code}"
        return 1
    fi
    if ! grep -qF "\"id\":\"${session_id}\"" "${get_body}" 2>/dev/null; then
        printf 'FAIL: GET /api/session response does not contain the created session id\n'
        return 1
    fi
    if ! grep -qF '"title":"kunpengtest-session"' "${get_body}" 2>/dev/null; then
        printf 'FAIL: GET /api/session response does not contain the created session title\n'
        return 1
    fi

    delete_body="${WORKDIR}/session-delete.json"
    if ! code="$(curl -sS --max-time 10 -u "opencode:${SERVER_PASSWORD}" \
        -o "${delete_body}" -w '%{http_code}' \
        -X DELETE "${BASE_URL}/api/session/${session_id}" 2>/dev/null)"; then
        code="000"
    fi
    if [ "${code}" != "204" ]; then
        printf 'FAIL: DELETE /api/session/%s returned HTTP %s\n' "${session_id}" "${code}"
        return 1
    fi

    after_body="${WORKDIR}/session-after-delete.json"
    if ! code="$(curl -sS --max-time 10 -u "opencode:${SERVER_PASSWORD}" \
        -o "${after_body}" -w '%{http_code}' \
        "${BASE_URL}/api/session/${session_id}" 2>/dev/null)"; then
        code="000"
    fi
    if [ "${code}" != "404" ]; then
        printf 'FAIL: GET deleted session returned HTTP %s, expected 404\n' "${code}"
        return 1
    fi
    if ! grep -qF '"SessionNotFoundError"' "${after_body}" 2>/dev/null; then
        printf 'FAIL: GET deleted session response lacked SessionNotFoundError\n'
        return 1
    fi

    printf 'PASS: serve API creates, reads, deletes, and rejects reading a deleted session\n'
    return 0
}

main() {
    local failures=0

    WORKDIR="$(mktemp -d)" || {
        printf 'FATAL: mktemp failed\n'
        return 1
    }

    test_version || failures=$((failures + 1))
    test_serve_session_api || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"
