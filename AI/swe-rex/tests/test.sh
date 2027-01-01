#!/bin/bash
set -o pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="swerex-remote"
HOST="127.0.0.1"
PORT="8000"
AUTH_TOKEN="oe-swerex-test-token"
SERVER_PID=""
SERVER_LOG=""

cleanup() {
    if [[ -n "${SERVER_PID}" ]] && kill -0 "${SERVER_PID}" 2>/dev/null; then
        kill "${SERVER_PID}" 2>/dev/null || true
        wait "${SERVER_PID}" 2>/dev/null || true
    fi
    if [[ -n "${SERVER_LOG}" && -f "${SERVER_LOG}" ]]; then
        rm -f "${SERVER_LOG}"
    fi
    rm -f "/tmp/swerex-oe-write-read.txt"
}
trap cleanup EXIT

api_call() {
    local method="$1" path="$2" body="${3:-}" token="${4:-${AUTH_TOKEN}}"

    python3 - "${method}" "${path}" "${body}" "${PORT}" "${token}" <<'PY'
import sys
import urllib.error
import urllib.request

method, path, body, port, token = sys.argv[1:6]
url = f"http://127.0.0.1:{port}{path}"
data = body.encode("utf-8") if body else None
req = urllib.request.Request(url, data=data, method=method)
req.add_header("X-API-Key", token)
if data is not None:
    req.add_header("Content-Type", "application/json")
try:
    with urllib.request.urlopen(req, timeout=10) as resp:
        sys.stdout.write(resp.read().decode("utf-8"))
except urllib.error.HTTPError as exc:
    detail = exc.read().decode("utf-8", errors="replace")
    sys.stderr.write(f"HTTP {exc.code}: {detail}\n")
    sys.exit(1)
except Exception as exc:
    sys.stderr.write(f"request error: {exc}\n")
    sys.exit(1)
PY
}

json_field() {
    local field="$1"

    python3 -c '
import json
import sys

try:
    data = json.load(sys.stdin)
except Exception:
    sys.exit(1)
value = data.get(sys.argv[1])
if value is None:
    sys.exit(1)
if isinstance(value, bool):
    print("true" if value else "false")
else:
    print(value, end="")
' "${field}"
}

test_version() {
    local output rc

    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found in PATH: %s\n' "${BINARY}" >&2
        return 1
    fi

    if output="$("${BINARY}" --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: --version exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${output}"
}

start_server() {
    local attempt output

    if ! command -v python3 >/dev/null 2>&1; then
        printf 'FAIL: python3 is required for HTTP client checks\n' >&2
        return 1
    fi

    SERVER_LOG="/tmp/swerex-server-${$}.log"
    "${BINARY}" --host "${HOST}" --port "${PORT}" --auth-token "${AUTH_TOKEN}" \
        >"${SERVER_LOG}" 2>&1 &
    SERVER_PID=$!

    for ((attempt = 0; attempt < 75; attempt++)); do
        if ! kill -0 "${SERVER_PID}" 2>/dev/null; then
            printf 'FAIL: swerex-remote exited before becoming ready\n' >&2
            if [[ -f "${SERVER_LOG}" ]]; then
                printf 'server log:\n%s\n' "$(<"${SERVER_LOG}")" >&2
            fi
            return 1
        fi
        if output="$(api_call GET /is_alive "" 2>/dev/null)"; then
            if [[ "${output}" == *'"is_alive": true'* || "${output}" == *'"is_alive":true'* ]]; then
                printf 'PASS: server ready and /is_alive reports alive\n'
                return 0
            fi
        fi
        sleep 0.2
    done

    printf 'FAIL: server did not become ready within bounded attempts\n' >&2
    if [[ -f "${SERVER_LOG}" ]]; then
        printf 'server log:\n%s\n' "$(<"${SERVER_LOG}")" >&2
    fi
    return 1
}

test_auth_guard() {
    local status

    status="$(python3 - "${PORT}" <<'PY'
import sys
import urllib.error
import urllib.request

port = sys.argv[1]
url = f"http://127.0.0.1:{port}/is_alive"
req = urllib.request.Request(url, method="GET")
req.add_header("X-API-Key", "definitely-wrong-token")
try:
    with urllib.request.urlopen(req, timeout=10) as resp:
        print(resp.status)
except urllib.error.HTTPError as exc:
    print(exc.code)
except Exception as exc:
    sys.stderr.write(f"request error: {exc}\n")
    print("000")
PY
)"

    if [[ "${status}" != "401" ]]; then
        printf 'FAIL: expected HTTP 401 for invalid API key, got %s\n' "${status}" >&2
        return 1
    fi

    printf 'PASS: invalid API key rejected with HTTP 401\n'
}

test_data_path() {
    local alive exec_result exec_code exec_stdout write_result read_result read_content visible_result visible_code visible_stdout

    if ! alive="$(api_call GET /is_alive "")"; then
        printf 'FAIL: /is_alive request failed\n' >&2
        return 1
    fi
    if [[ "${alive}" != *'"is_alive": true'* && "${alive}" != *'"is_alive":true'* ]]; then
        printf 'FAIL: /is_alive did not report alive: %s\n' "${alive}" >&2
        return 1
    fi

    if ! exec_result="$(api_call POST /execute '{"command":["bash","-c","printf rex-execute-ok"],"timeout":10}')"; then
        printf 'FAIL: /execute request failed\n' >&2
        return 1
    fi
    if ! exec_code="$(printf '%s' "${exec_result}" | json_field exit_code)"; then
        printf 'FAIL: /execute response missing exit_code: %s\n' "${exec_result}" >&2
        return 1
    fi
    if ! exec_stdout="$(printf '%s' "${exec_result}" | json_field stdout)"; then
        printf 'FAIL: /execute response missing stdout: %s\n' "${exec_result}" >&2
        return 1
    fi
    if [[ "${exec_code}" != "0" || "${exec_stdout}" != "rex-execute-ok" ]]; then
        printf 'FAIL: /execute returned unexpected result: %s\n' "${exec_result}" >&2
        return 1
    fi

    if ! write_result="$(api_call POST /write_file '{"path":"/tmp/swerex-oe-write-read.txt","content":"swerex-persisted-content"}')"; then
        printf 'FAIL: /write_file request failed\n' >&2
        return 1
    fi

    if ! read_result="$(api_call POST /read_file '{"path":"/tmp/swerex-oe-write-read.txt"}')"; then
        printf 'FAIL: /read_file request failed\n' >&2
        return 1
    fi
    if ! read_content="$(printf '%s' "${read_result}" | json_field content)"; then
        printf 'FAIL: /read_file response missing content: %s\n' "${read_result}" >&2
        return 1
    fi
    if [[ "${read_content}" != "swerex-persisted-content" ]]; then
        printf 'FAIL: /read_file did not return written content: %s\n' "${read_result}" >&2
        return 1
    fi

    if ! visible_result="$(api_call POST /execute '{"command":["cat","/tmp/swerex-oe-write-read.txt"],"timeout":10}')"; then
        printf 'FAIL: /execute cat request failed\n' >&2
        return 1
    fi
    if ! visible_code="$(printf '%s' "${visible_result}" | json_field exit_code)"; then
        printf 'FAIL: /execute cat response missing exit_code: %s\n' "${visible_result}" >&2
        return 1
    fi
    if ! visible_stdout="$(printf '%s' "${visible_result}" | json_field stdout)"; then
        printf 'FAIL: /execute cat response missing stdout: %s\n' "${visible_result}" >&2
        return 1
    fi
    if [[ "${visible_code}" != "0" || "${visible_stdout}" != "swerex-persisted-content" ]]; then
        printf 'FAIL: written file not visible to /execute: %s\n' "${visible_result}" >&2
        return 1
    fi

    printf 'PASS: /execute returned exact command output and exit code\n'
    printf 'PASS: /write_file then /read_file round-trip preserved content\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi

    if start_server; then
        if ! test_auth_guard; then
            failures=$((failures + 1))
        fi
        if ! test_data_path; then
            failures=$((failures + 1))
        fi
    else
        failures=$((failures + 1))
    fi

    if ((failures > 0)); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
