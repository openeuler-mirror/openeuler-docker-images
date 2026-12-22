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
    python3 - "${PORT}" <<'PY'
import sys
import urllib.error
import urllib.request

port = sys.argv[1]
url = f"http://127.0.0.1:{port}/is_alive"
req = urllib.request.Request(url, method="GET")
req.add_header("X-API-Key", "definitely-wrong-token")
try:
    with urllib.request.urlopen(req, timeout=10) as resp:
        sys.stderr.write(f"FAIL: invalid API key accepted with HTTP {resp.status}\n")
        sys.exit(1)
except urllib.error.HTTPError as exc:
    if exc.code != 401:
        sys.stderr.write(f"FAIL: expected HTTP 401 for invalid API key, got {exc.code}\n")
        sys.exit(1)
except Exception as exc:
    sys.stderr.write(f"FAIL: auth check request error: {exc}\n")
    sys.exit(1)

print("PASS: invalid API key rejected with HTTP 401")
PY
}

test_data_path() {
    python3 - "${PORT}" "${AUTH_TOKEN}" <<'PY'
import json
import sys
import urllib.error
import urllib.request

port, token = sys.argv[1:3]
base = f"http://127.0.0.1:{port}"
target_file = "/tmp/swerex-oe-write-read.txt"
expected_content = "swerex-persisted-content"


def post(path, payload):
    req = urllib.request.Request(
        base + path,
        data=json.dumps(payload).encode("utf-8"),
        method="POST",
        headers={
            "Content-Type": "application/json",
            "X-API-Key": token,
        },
    )
    try:
        with urllib.request.urlopen(req, timeout=15) as resp:
            return json.loads(resp.read().decode("utf-8"))
    except urllib.error.HTTPError as exc:
        detail = exc.read().decode("utf-8", errors="replace")
        sys.stderr.write(f"FAIL: POST {path} returned HTTP {exc.code}: {detail}\n")
        sys.exit(1)


alive_req = urllib.request.Request(base + "/is_alive", method="GET")
alive_req.add_header("X-API-Key", token)
with urllib.request.urlopen(alive_req, timeout=10) as resp:
    alive = json.loads(resp.read().decode("utf-8"))
if alive.get("is_alive") is not True:
    sys.stderr.write(f"FAIL: /is_alive did not report alive: {alive}\n")
    sys.exit(1)

exec_result = post(
    "/execute",
    {"command": ["bash", "-c", "printf 'rex-execute-ok'"], "timeout": 10},
)
if exec_result.get("exit_code") != 0 or exec_result.get("stdout") != "rex-execute-ok":
    sys.stderr.write(f"FAIL: /execute returned unexpected result: {exec_result}\n")
    sys.exit(1)

post("/write_file", {"path": target_file, "content": expected_content})
read_result = post("/read_file", {"path": target_file})
if read_result.get("content") != expected_content:
    sys.stderr.write(f"FAIL: /read_file did not return written content: {read_result}\n")
    sys.exit(1)

visible_result = post("/execute", {"command": ["cat", target_file], "timeout": 10})
if visible_result.get("exit_code") != 0 or visible_result.get("stdout") != expected_content:
    sys.stderr.write(f"FAIL: written file not visible to /execute: {visible_result}\n")
    sys.exit(1)

print("PASS: /execute returned exact command output and exit code")
print("PASS: /write_file then /read_file round-trip preserved content")
PY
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
