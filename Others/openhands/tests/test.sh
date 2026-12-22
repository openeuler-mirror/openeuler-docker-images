#!/bin/bash
# Functional tests for the openeuler/openhands image (OpenHands Agent Canvas).
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

CANVAS_DIR="/opt/agent-canvas"
CANVAS_PORT="8000"
OPENHANDS_HOME="/home/openhands"
SERVICE_PID=""
WORK_DIR=""
UPLOAD_DIR=""

cleanup() {
    if [[ -n "${SERVICE_PID}" ]]; then
        kill -TERM "${SERVICE_PID}" 2>/dev/null
        for _ in {1..20}; do
            kill -0 "${SERVICE_PID}" 2>/dev/null || break
            sleep 0.5
        done
        kill -KILL "${SERVICE_PID}" 2>/dev/null
        wait "${SERVICE_PID}" 2>/dev/null
        SERVICE_PID=""
    fi
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
    if [[ -n "${UPLOAD_DIR}" && -d "${UPLOAD_DIR}" ]]; then
        rm -rf "${UPLOAD_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local pkg_version

    if ! command -v node >/dev/null 2>&1; then
        printf 'FAIL: node is not available in the runtime image\n' >&2
        return 1
    fi
    if ! pkg_version="$(node -p "require('${CANVAS_DIR}/package.json').version" 2>&1)"; then
        printf 'FAIL: cannot read Agent Canvas package version: %s\n' \
            "${pkg_version}" >&2
        return 1
    fi
    if [[ "${pkg_version}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: expected OpenHands version %s, got %s\n' \
            "${EXPECTED_VERSION}" "${pkg_version}" >&2
        return 1
    fi
    printf 'PASS: OpenHands reports exact version %s\n' "${pkg_version}"
}

test_runtime_identity() {
    local passwd_entry openhands_uid probe_home probe_projects content

    if ! passwd_entry="$(grep -E '^openhands:[^:]*:[1-9][0-9]*:' /etc/passwd)"; then
        printf 'FAIL: non-root runtime user "openhands" not present in /etc/passwd\n' >&2
        return 1
    fi
    IFS=: read -r _ _ openhands_uid _ <<< "${passwd_entry}"
    if [[ "${EUID}" -ne "${openhands_uid}" ]]; then
        printf 'FAIL: runtime user is not openhands (euid=%s, openhands uid=%s)\n' \
            "${EUID}" "${openhands_uid}" >&2
        return 1
    fi
    if [[ ! -d "${OPENHANDS_HOME}/.openhands" || ! -d /projects ]]; then
        printf 'FAIL: persistence or workspace directory missing\n' >&2
        return 1
    fi

    probe_home="${OPENHANDS_HOME}/.openhands/.write-probe-$$"
    probe_projects="/projects/.write-probe-$$"
    content="openhands-write-read-$$"

    if ! printf '%s\n' "${content}" > "${probe_home}"; then
        printf 'FAIL: cannot write to %s/.openhands\n' "${OPENHANDS_HOME}" >&2
        return 1
    fi
    if [[ "$(<"${probe_home}")" != "${content}" ]]; then
        printf 'FAIL: write/read mismatch in %s/.openhands\n' "${OPENHANDS_HOME}" >&2
        rm -f "${probe_home}"
        return 1
    fi
    rm -f "${probe_home}"

    if ! printf '%s\n' "${content}" > "${probe_projects}"; then
        printf 'FAIL: cannot write to /projects\n' >&2
        return 1
    fi
    if [[ "$(<"${probe_projects}")" != "${content}" ]]; then
        printf 'FAIL: write/read mismatch in /projects\n' >&2
        rm -f "${probe_projects}"
        return 1
    fi
    rm -f "${probe_projects}"

    printf 'PASS: non-root runtime user openhands (uid=%s) can write and read state and projects dirs\n' \
        "${openhands_uid}"
}

test_runtime_assets() {
    local path

    for path in \
        "${CANVAS_DIR}/entrypoint.sh" \
        "${CANVAS_DIR}/static-server.mjs" \
        "${CANVAS_DIR}/frontend/index.html" \
        "${CANVAS_DIR}/defaults.env" \
        "${CANVAS_DIR}/tools/canvas_ui_tool.py" \
        /opt/config/features.json; do
        if [[ ! -e "${path}" ]]; then
            printf 'FAIL: required runtime asset missing: %s\n' "${path}" >&2
            return 1
        fi
    done
    if [[ ! -x "${CANVAS_DIR}/entrypoint.sh" ]]; then
        printf 'FAIL: entrypoint is not executable\n' >&2
        return 1
    fi
    if ! command -v openhands-agent-server >/dev/null 2>&1; then
        printf 'FAIL: openhands-agent-server command not found\n' >&2
        return 1
    fi
    printf 'PASS: Agent Canvas runtime assets and openhands-agent-server are present\n'
}

test_services() {
    local api_key logfile deadline ready health_body automation_health_body
    local canvas_body server_info served_version payload_content payload_path
    local upload_body downloaded

    if ! WORK_DIR="$(mktemp -d)"; then
        printf 'FAIL: cannot create temporary working directory\n' >&2
        return 1
    fi
    logfile="${WORK_DIR}/service.log"
    api_key="openhands-test-session-key-$$"
    payload_content="openhands-api-roundtrip-$$"
    UPLOAD_DIR="/projects/openhands-test-$$"
    payload_path="${UPLOAD_DIR}/payload.txt"

    if ! printf '%s\n' "${payload_content}" > "${WORK_DIR}/payload.txt"; then
        printf 'FAIL: cannot create upload payload\n' >&2
        return 1
    fi

    env HOME="${OPENHANDS_HOME}" PORT="${CANVAS_PORT}" \
        OH_SESSION_API_KEYS_0="${api_key}" \
        LOCAL_BACKEND_API_KEY="${api_key}" \
        tini -- "${CANVAS_DIR}/entrypoint.sh" >"${logfile}" 2>&1 &
    SERVICE_PID=$!

    deadline=$((SECONDS + 180))
    ready=0
    while (( SECONDS < deadline )); do
        if curl -fsS --max-time 2 "http://127.0.0.1:${CANVAS_PORT}/health" >/dev/null 2>&1 && \
           curl -fsS --max-time 2 "http://127.0.0.1:${CANVAS_PORT}/api/automation/health" >/dev/null 2>&1 && \
           curl -fsS --max-time 2 "http://127.0.0.1:${CANVAS_PORT}/canvas/" >/dev/null 2>&1; then
            ready=1
            break
        fi
        if ! kill -0 "${SERVICE_PID}" 2>/dev/null; then
            break
        fi
        sleep 2
    done
    if (( ready != 1 )); then
        printf 'FAIL: Agent Canvas services did not become healthy on port %s\n' \
            "${CANVAS_PORT}" >&2
        if [[ -f "${logfile}" ]]; then
            tail -n 80 "${logfile}" >&2
        fi
        return 1
    fi

    if ! health_body="$(curl -fsS --max-time 5 "http://127.0.0.1:${CANVAS_PORT}/health")"; then
        printf 'FAIL: agent-server /health request failed\n' >&2
        return 1
    fi
    if ! grep -q '"status"[[:space:]]*:[[:space:]]*"ok"' <<< "${health_body}"; then
        printf 'FAIL: unexpected agent-server /health response: %s\n' "${health_body}" >&2
        return 1
    fi

    if ! automation_health_body="$(curl -fsS --max-time 5 "http://127.0.0.1:${CANVAS_PORT}/api/automation/health")"; then
        printf 'FAIL: automation /api/automation/health request failed\n' >&2
        return 1
    fi
    if ! grep -q '"status"[[:space:]]*:[[:space:]]*"ok"' <<< "${automation_health_body}"; then
        printf 'FAIL: unexpected automation health response: %s\n' "${automation_health_body}" >&2
        return 1
    fi

    if ! canvas_body="$(curl -fsS --max-time 5 "http://127.0.0.1:${CANVAS_PORT}/canvas/")"; then
        printf 'FAIL: frontend /canvas/ request failed\n' >&2
        return 1
    fi
    if ! grep -qi '<html' <<< "${canvas_body}"; then
        printf 'FAIL: /canvas/ did not return the frontend HTML document\n' >&2
        return 1
    fi

    if ! server_info="$(curl -fsS --max-time 5 "http://127.0.0.1:${CANVAS_PORT}/server_info")"; then
        printf 'FAIL: agent-server /server_info request failed\n' >&2
        return 1
    fi
    if ! served_version="$(python -c 'import json, sys; info = json.load(sys.stdin); version = info.get("version"); assert isinstance(version, str) and version; print(version)' <<< "${server_info}" 2>&1)"; then
        printf 'FAIL: /server_info did not report a version: %s\n' "${served_version}" >&2
        return 1
    fi

    if ! upload_body="$(curl -fsS --max-time 15 -X POST \
        -H "X-Session-API-Key: ${api_key}" \
        -F "file=@${WORK_DIR}/payload.txt" \
        "http://127.0.0.1:${CANVAS_PORT}/api/file/upload?path=${payload_path}" 2>&1)"; then
        printf 'FAIL: file upload through /api/file/upload failed: %s\n' "${upload_body}" >&2
        return 1
    fi
    if ! python -c 'import json, sys; result = json.load(sys.stdin); assert isinstance(result.get("file_size"), int) and result["file_size"] > 0' <<< "${upload_body}" 2>/dev/null; then
        printf 'FAIL: unexpected /api/file/upload response: %s\n' "${upload_body}" >&2
        return 1
    fi
    if [[ ! -f "${payload_path}" ]]; then
        printf 'FAIL: uploaded file was not written to %s\n' "${payload_path}" >&2
        return 1
    fi

    downloaded="${WORK_DIR}/downloaded.txt"
    if ! curl -fsS --max-time 15 \
        -H "X-Session-API-Key: ${api_key}" \
        -o "${downloaded}" \
        "http://127.0.0.1:${CANVAS_PORT}/api/file/download?path=${payload_path}"; then
        printf 'FAIL: file download through /api/file/download failed\n' >&2
        return 1
    fi
    if [[ "$(<"${downloaded}")" != "${payload_content}" ]]; then
        printf 'FAIL: downloaded content does not match uploaded payload\n' >&2
        return 1
    fi

    printf 'PASS: Agent Canvas, agent-server (%s), automation and proxied upload/download data path work\n' \
        "${served_version}"
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_runtime_identity; then
        failures=$((failures + 1))
    fi
    if ! test_runtime_assets; then
        failures=$((failures + 1))
    fi
    if ! test_services; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
    return 0
}

main "$@"
