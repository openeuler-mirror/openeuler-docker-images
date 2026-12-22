#!/bin/bash
# KunpengTest: version-evidence=upstream
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

ENTRYPOINT="/opt/agent-canvas/entrypoint.sh"
FRONTEND_DIR="/opt/agent-canvas/frontend"
OPENHANDS_HOME="/home/openhands/.openhands"
PROJECTS_DIR="/projects"
PORT="${PORT:-8000}"
BASE_URL="http://127.0.0.1:${PORT}"

WORK_DIR=""
SERVER_PID=""
SERVER_LOG=""
SERVICE_READY=0
STATE_PROBE=""
PROJECTS_PROBE=""

stop_service() {
    local pid="${SERVER_PID}"
    local attempt=0

    if [[ -z "${pid}" ]]; then
        return 0
    fi
    kill -TERM -- "-${pid}" 2>/dev/null
    while kill -0 -- "-${pid}" 2>/dev/null && (( attempt < 80 )); do
        sleep 0.25
        attempt=$((attempt + 1))
    done
    if kill -0 -- "-${pid}" 2>/dev/null; then
        kill -KILL -- "-${pid}" 2>/dev/null
    fi
    SERVER_PID=""
    SERVICE_READY=0
}

cleanup() {
    stop_service
    if [[ -n "${STATE_PROBE}" ]]; then
        rm -f "${STATE_PROBE}"
    fi
    if [[ -n "${PROJECTS_PROBE}" ]]; then
        rm -f "${PROJECTS_PROBE}"
    fi
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

start_service() {
    local label="$1"

    SERVER_LOG="${WORK_DIR}/entrypoint-${label}.log"
    SERVER_PID="$(python3 - "${ENTRYPOINT}" "${SERVER_LOG}" <<'PY'
import subprocess
import sys

entrypoint, log_path = sys.argv[1], sys.argv[2]
with open(log_path, "ab") as log_handle:
    process = subprocess.Popen(
        [entrypoint],
        stdin=subprocess.DEVNULL,
        stdout=log_handle,
        stderr=subprocess.STDOUT,
        start_new_session=True,
        close_fds=True,
    )
print(process.pid)
PY
)" || return 1
    if [[ -z "${SERVER_PID}" ]]; then
        printf 'FAIL: could not start entrypoint\n' >&2
        return 1
    fi
    return 0
}

wait_for_service_ready() {
    local attempt http_code

    SERVICE_READY=0
    for (( attempt = 0; attempt < 300; attempt++ )); do
        if ! kill -0 -- "-${SERVER_PID}" 2>/dev/null; then
            printf 'FAIL: OpenHands entrypoint exited before becoming ready\n' >&2
            tail -n 80 "${SERVER_LOG}" >&2
            return 1
        fi
        if http_code="$(curl -sS -o "${WORK_DIR}/health.json" -w '%{http_code}' \
            --max-time 3 "${BASE_URL}/health" 2>>"${WORK_DIR}/curl.err")"; then
            if [[ "${http_code}" == "200" ]]; then
                SERVICE_READY=1
                return 0
            fi
        fi
        sleep 1
    done

    printf 'FAIL: unified ingress did not return HTTP 200 from /health within 300s\n' >&2
    tail -n 80 "${SERVER_LOG}" >&2
    if [[ -f "${WORK_DIR}/curl.err" ]]; then
        tail -n 20 "${WORK_DIR}/curl.err" >&2
    fi
    return 1
}

test_runtime_user() {
    local user

    if ! user="$(id -un 2>&1)"; then
        printf 'FAIL: could not determine runtime user\n' >&2
        return 1
    fi
    if [[ "${user}" != "openhands" ]]; then
        printf 'FAIL: expected runtime user <openhands>, got <%s>\n' "${user}" >&2
        return 1
    fi
    if [[ "${HOME:-}" != "/home/openhands" ]]; then
        printf 'FAIL: expected HOME </home/openhands>, got <%s>\n' "${HOME:-}" >&2
        return 1
    fi

    printf 'PASS: runtime user is openhands with HOME=/home/openhands\n'
}

test_persistence_directories() {
    local token read_back

    token="kunpengtest-$$-${RANDOM}"
    STATE_PROBE="${OPENHANDS_HOME}/.kunpengtest-probe-$$"
    PROJECTS_PROBE="${PROJECTS_DIR}/.kunpengtest-probe-$$"

    if ! printf '%s' "${token}" > "${STATE_PROBE}" 2>/dev/null; then
        printf 'FAIL: persistence directory is not writable: %s\n' "${OPENHANDS_HOME}" >&2
        return 1
    fi
    if ! read_back="$(cat "${STATE_PROBE}" 2>/dev/null)"; then
        printf 'FAIL: persistence file is not readable: %s\n' "${STATE_PROBE}" >&2
        return 1
    fi
    if [[ "${read_back}" != "${token}" ]]; then
        printf 'FAIL: persistence read-back mismatch: expected=<%s> actual=<%s>\n' \
            "${token}" "${read_back}" >&2
        return 1
    fi

    if ! printf '%s' "${token}" > "${PROJECTS_PROBE}" 2>/dev/null; then
        printf 'FAIL: projects directory is not writable: %s\n' "${PROJECTS_DIR}" >&2
        return 1
    fi
    if ! read_back="$(cat "${PROJECTS_PROBE}" 2>/dev/null)"; then
        printf 'FAIL: projects file is not readable: %s\n' "${PROJECTS_PROBE}" >&2
        return 1
    fi
    if [[ "${read_back}" != "${token}" ]]; then
        printf 'FAIL: projects read-back mismatch: expected=<%s> actual=<%s>\n' \
            "${token}" "${read_back}" >&2
        return 1
    fi

    printf 'PASS: persistence directories are writable and readable\n'
}

test_frontend_version() {
    local found

    if [[ ! -d "${FRONTEND_DIR}" ]]; then
        printf 'FAIL: frontend build directory is missing: %s\n' "${FRONTEND_DIR}" >&2
        return 1
    fi

    if ! found="$(python3 - "${FRONTEND_DIR}" "${EXPECTED_VERSION}" <<'PY'
import os
import re
import sys

root, expected = sys.argv[1], sys.argv[2]
version = re.escape(expected)
field_pattern = re.compile(
    r"""(?:["'`]?(?:package_version|client_version)["'`]?\s*:\s*["'`]"""
    + version
    + r"""["'`])|(?:\bname\s*:\s*["'`]@openhands/agent-canvas["'`]\s*,\s*version\s*:\s*["'`]"""
    + version
    + r"""["'`])"""
)
for dirpath, _, filenames in os.walk(root):
    for name in filenames:
        if not name.endswith((".js", ".mjs")):
            continue
        path = os.path.join(dirpath, name)
        try:
            with open(path, "r", encoding="utf-8", errors="ignore") as handle:
                content = handle.read()
        except OSError:
            continue
        if field_pattern.search(content):
            print(path)
            raise SystemExit(0)
raise SystemExit(1)
PY
)"; then
        printf 'FAIL: frontend build metadata field (package_version/client_version) does not equal %s under %s\n' \
            "${EXPECTED_VERSION}" "${FRONTEND_DIR}" >&2
        return 1
    fi

    printf 'PASS: frontend build metadata field embeds exact version %s (%s)\n' \
        "${EXPECTED_VERSION}" "${found}"
}

test_service_start() {
    local secret_file

    WORK_DIR="$(mktemp -d)" || {
        printf 'FAIL: could not create temporary work directory\n' >&2
        return 1
    }

    if ! start_service "first"; then
        return 1
    fi
    if ! wait_for_service_ready; then
        return 1
    fi

    secret_file="${OPENHANDS_HOME}/agent-canvas/secret-key.txt"
    if [[ ! -s "${secret_file}" ]]; then
        printf 'FAIL: entrypoint did not persist secret key at %s\n' "${secret_file}" >&2
        tail -n 80 "${SERVER_LOG}" >&2
        return 1
    fi

    printf 'PASS: entrypoint started unified ingress on port %s and persisted state\n' "${PORT}"
}

test_http_protocol() {
    local code canvas_marker

    if [[ "${SERVICE_READY}" -ne 1 ]]; then
        printf 'FAIL: service is not running\n' >&2
        return 1
    fi

    if ! code="$(curl -sS -o "${WORK_DIR}/health.json" -w '%{http_code}' \
        --max-time 10 "${BASE_URL}/health" 2>>"${WORK_DIR}/curl.err")"; then
        printf 'FAIL: GET /health request failed\n' >&2
        return 1
    fi
    if [[ "${code}" != "200" ]]; then
        printf 'FAIL: GET /health returned HTTP %s: %s\n' \
            "${code}" "$(cat "${WORK_DIR}/health.json" 2>/dev/null)" >&2
        return 1
    fi
    if ! python3 - "${WORK_DIR}/health.json" <<'PY'
import json
import sys

with open(sys.argv[1], encoding="utf-8") as handle:
    payload = json.load(handle)
if payload.get("status") != "ok":
    raise SystemExit(1)
PY
    then
        printf 'FAIL: /health response is not status=ok: %s\n' \
            "$(cat "${WORK_DIR}/health.json" 2>/dev/null)" >&2
        return 1
    fi

    if ! code="$(curl -sS -o "${WORK_DIR}/server-info.json" -w '%{http_code}' \
        --max-time 10 "${BASE_URL}/server_info" 2>>"${WORK_DIR}/curl.err")"; then
        printf 'FAIL: GET /server_info request failed\n' >&2
        return 1
    fi
    if [[ "${code}" != "200" ]]; then
        printf 'FAIL: GET /server_info returned HTTP %s: %s\n' \
            "${code}" "$(cat "${WORK_DIR}/server-info.json" 2>/dev/null)" >&2
        return 1
    fi
    if ! python3 - "${WORK_DIR}/server-info.json" <<'PY'
import json
import sys
from importlib.metadata import version

with open(sys.argv[1], encoding="utf-8") as handle:
    info = json.load(handle)

served = info.get("version")
served_tools = info.get("tools_version")
installed_server = version("openhands-agent-server")
installed_tools = version("openhands-tools")

if not isinstance(served, str) or not served.strip() or served == "unknown":
    print(f"invalid served version: {served!r}", file=sys.stderr)
    raise SystemExit(1)
if served != installed_server:
    print(
        f"served agent-server version <{served}> != installed <{installed_server}>",
        file=sys.stderr,
    )
    raise SystemExit(1)
if served_tools != installed_tools:
    print(
        f"served tools version <{served_tools}> != installed <{installed_tools}>",
        file=sys.stderr,
    )
    raise SystemExit(1)
if served != served_tools:
    print(
        f"agent-server <{served}> and tools <{served_tools}> versions differ",
        file=sys.stderr,
    )
    raise SystemExit(1)
PY
    then
        printf 'FAIL: /server_info version does not exactly match the installed agent-server/tools release: %s\n' \
            "$(cat "${WORK_DIR}/server-info.json" 2>/dev/null)" >&2
        return 1
    fi

    if ! code="$(curl -sS -o "${WORK_DIR}/canvas.html" -w '%{http_code}' \
        --max-time 10 "${BASE_URL}/canvas/" 2>>"${WORK_DIR}/curl.err")"; then
        printf 'FAIL: GET /canvas/ request failed\n' >&2
        return 1
    fi
    if [[ "${code}" != "200" ]]; then
        printf 'FAIL: GET /canvas/ returned HTTP %s\n' "${code}" >&2
        return 1
    fi
    canvas_marker="__AGENT_CANVAS_BASE_PATH__"
    if ! grep -F -q "${canvas_marker}" "${WORK_DIR}/canvas.html"; then
        printf 'FAIL: /canvas/ response is not the injected Canvas index.html (missing %s)\n' \
            "${canvas_marker}" >&2
        return 1
    fi
    if ! grep -F -q "<html" "${WORK_DIR}/canvas.html"; then
        printf 'FAIL: /canvas/ response is not HTML\n' >&2
        return 1
    fi

    printf 'PASS: /health, /server_info and /canvas/ serve the real application protocol\n'
}

assert_settings_rejected() {
    local label="$1" method="$2" header_key="$3" header_value="$4"
    local code payload_arg

    payload_arg=()
    if [[ "${method}" == "PATCH" ]]; then
        payload_arg=(
            -X PATCH
            -H 'Content-Type: application/json'
            --data '{"misc_settings_diff":{"app_preferences":{"git_user_name":"unauthorized"}}}'
        )
    fi

    if [[ -n "${header_key}" ]]; then
        if ! code="$(curl -sS -o "${WORK_DIR}/settings-reject.json" -w '%{http_code}' \
            --max-time 10 \
            "${payload_arg[@]}" \
            -H "${header_key}: ${header_value}" \
            "${BASE_URL}/api/settings" 2>>"${WORK_DIR}/curl.err")"; then
            printf 'FAIL: %s request failed\n' "${label}" >&2
            return 1
        fi
    else
        if ! code="$(curl -sS -o "${WORK_DIR}/settings-reject.json" -w '%{http_code}' \
            --max-time 10 \
            "${payload_arg[@]}" \
            "${BASE_URL}/api/settings" 2>>"${WORK_DIR}/curl.err")"; then
            printf 'FAIL: %s request failed\n' "${label}" >&2
            return 1
        fi
    fi

    if [[ "${code}" != "401" && "${code}" != "403" ]]; then
        printf 'FAIL: %s expected HTTP 401/403, got %s: %s\n' \
            "${label}" "${code}" "$(cat "${WORK_DIR}/settings-reject.json" 2>/dev/null)" >&2
        return 1
    fi
    return 0
}

test_settings_auth_and_persistence() {
    local key_file session_key key_after marker payload code

    if [[ "${SERVICE_READY}" -ne 1 ]]; then
        printf 'FAIL: service is not running\n' >&2
        return 1
    fi

    key_file="${OPENHANDS_HOME}/agent-canvas/api-key.txt"
    if [[ ! -s "${key_file}" ]]; then
        printf 'FAIL: entrypoint did not persist session API key at %s\n' "${key_file}" >&2
        return 1
    fi
    if ! session_key="$(cat "${key_file}" 2>/dev/null)"; then
        printf 'FAIL: could not read session API key from %s\n' "${key_file}" >&2
        return 1
    fi
    if [[ -z "${session_key}" ]]; then
        printf 'FAIL: persisted session API key is empty\n' >&2
        return 1
    fi

    if ! assert_settings_rejected "GET /api/settings without key" GET "" ""; then
        return 1
    fi
    if ! assert_settings_rejected "PATCH /api/settings without key" PATCH "" ""; then
        return 1
    fi
    if ! assert_settings_rejected "GET /api/settings with wrong key" GET "X-Session-API-Key" "wrong-${session_key}"; then
        return 1
    fi
    if ! assert_settings_rejected "PATCH /api/settings with wrong key" PATCH "X-Session-API-Key" "wrong-${session_key}"; then
        return 1
    fi

    marker="kunpengtest-$$-${RANDOM}"
    payload="$(printf '{"misc_settings_diff":{"app_preferences":{"git_user_name":"%s"}}}' "${marker}")"

    if ! code="$(curl -sS -o "${WORK_DIR}/settings-patch.json" -w '%{http_code}' \
        --max-time 15 \
        -X PATCH \
        -H "X-Session-API-Key: ${session_key}" \
        -H 'Content-Type: application/json' \
        --data "${payload}" \
        "${BASE_URL}/api/settings" 2>>"${WORK_DIR}/curl.err")"; then
        printf 'FAIL: PATCH /api/settings request failed\n' >&2
        return 1
    fi
    if [[ "${code}" != "200" ]]; then
        printf 'FAIL: PATCH /api/settings returned HTTP %s: %s\n' \
            "${code}" "$(cat "${WORK_DIR}/settings-patch.json" 2>/dev/null)" >&2
        return 1
    fi

    if ! code="$(curl -sS -o "${WORK_DIR}/settings-get.json" -w '%{http_code}' \
        --max-time 15 \
        -H "X-Session-API-Key: ${session_key}" \
        "${BASE_URL}/api/settings" 2>>"${WORK_DIR}/curl.err")"; then
        printf 'FAIL: GET /api/settings request failed\n' >&2
        return 1
    fi
    if [[ "${code}" != "200" ]]; then
        printf 'FAIL: GET /api/settings returned HTTP %s: %s\n' \
            "${code}" "$(cat "${WORK_DIR}/settings-get.json" 2>/dev/null)" >&2
        return 1
    fi

    if ! python3 - "${WORK_DIR}/settings-get.json" "${marker}" <<'PY'
import json
import sys

with open(sys.argv[1], encoding="utf-8") as handle:
    data = json.load(handle)
marker = sys.argv[2]
misc = data.get("misc_settings")
actual = None
if isinstance(misc, dict):
    prefs = misc.get("app_preferences")
    if isinstance(prefs, dict):
        actual = prefs.get("git_user_name")
if actual != marker:
    print(f"expected marker=<{marker}> actual=<{actual}>", file=sys.stderr)
    raise SystemExit(1)
PY
    then
        printf 'FAIL: GET /api/settings did not return the persisted PATCH marker\n' >&2
        return 1
    fi

    stop_service
    if ! start_service "second"; then
        return 1
    fi
    if ! wait_for_service_ready; then
        return 1
    fi

    if ! key_after="$(cat "${key_file}" 2>/dev/null)"; then
        printf 'FAIL: could not read persisted session API key after restart\n' >&2
        return 1
    fi
    if [[ "${key_after}" != "${session_key}" ]]; then
        printf 'FAIL: session API key changed across restart\n' >&2
        return 1
    fi

    if ! code="$(curl -sS -o "${WORK_DIR}/settings-after-restart.json" -w '%{http_code}' \
        --max-time 15 \
        -H "X-Session-API-Key: ${session_key}" \
        "${BASE_URL}/api/settings" 2>>"${WORK_DIR}/curl.err")"; then
        printf 'FAIL: GET /api/settings after restart failed\n' >&2
        return 1
    fi
    if [[ "${code}" != "200" ]]; then
        printf 'FAIL: GET /api/settings after restart returned HTTP %s: %s\n' \
            "${code}" "$(cat "${WORK_DIR}/settings-after-restart.json" 2>/dev/null)" >&2
        return 1
    fi

    if ! python3 - "${WORK_DIR}/settings-after-restart.json" "${marker}" <<'PY'
import json
import sys

with open(sys.argv[1], encoding="utf-8") as handle:
    data = json.load(handle)
marker = sys.argv[2]
misc = data.get("misc_settings")
actual = None
if isinstance(misc, dict):
    prefs = misc.get("app_preferences")
    if isinstance(prefs, dict):
        actual = prefs.get("git_user_name")
if actual != marker:
    print(f"expected marker=<{marker}> actual=<{actual}>", file=sys.stderr)
    raise SystemExit(1)
PY
    then
        printf 'FAIL: /api/settings marker did not survive entrypoint restart\n' >&2
        return 1
    fi

    printf 'PASS: /api/settings rejects missing/invalid keys and persists marker across restart\n'
}

main() {
    local failures=0

    if ! test_runtime_user; then
        failures=$((failures + 1))
    fi
    if ! test_persistence_directories; then
        failures=$((failures + 1))
    fi
    if ! test_frontend_version; then
        failures=$((failures + 1))
    fi
    if ! test_service_start; then
        failures=$((failures + 1))
    fi
    if ! test_http_protocol; then
        failures=$((failures + 1))
    fi
    if ! test_settings_auth_and_persistence; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
