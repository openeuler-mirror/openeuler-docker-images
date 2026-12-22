#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="opensandbox-server"
CONFIG_PATH="/etc/opensandbox/config.toml"
DATA_DIR="/var/lib/opensandbox"
STORE_DB="${DATA_DIR}/opensandbox.db"
SERVER_HOST="127.0.0.1"
SERVER_PORT="8080"
DOCKER_PORT="23750"
WORK_DIR=""
SERVER_PID=""
DOCKER_PID=""

cleanup() {
    local pid
    for pid in "${SERVER_PID}" "${DOCKER_PID}"; do
        if [[ -n "${pid}" ]] && kill -0 "${pid}" 2>/dev/null; then
            kill "${pid}" 2>/dev/null
            wait "${pid}" 2>/dev/null
        fi
    done
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

http_get() {
    local url="$1"
    python3 - "${url}" <<'PY'
import sys
import urllib.request

with urllib.request.urlopen(sys.argv[1], timeout=5) as resp:
    sys.stdout.write(resp.read().decode("utf-8"))
PY
}

test_identity_and_binary() {
    local uid

    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${BINARY}" >&2
        return 1
    fi

    uid="$(id -u)"
    if [[ "${uid}" != "0" ]]; then
        printf 'FAIL: expected runtime uid 0 from Dockerfile USER root, got <%s>\n' "${uid}" >&2
        return 1
    fi

    printf 'PASS: binary %s present and runtime user is root (uid 0)\n' "${BINARY}"
}

test_version() {
    local output rc

    if output="$(python3 -c 'import importlib.metadata as m; print(m.version("opensandbox-server"))' 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: installed package version lookup exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact installed package version: %s\n' "${output}"
}

test_init_config() {
    local dest="${WORK_DIR}/generated.toml" output rc

    if output="$("${BINARY}" init-config "${dest}" --example docker 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: init-config exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != *"Wrote example config (docker) to ${dest}"* ]]; then
        printf 'FAIL: unexpected init-config output: %s\n' "${output}" >&2
        return 1
    fi

    if [[ ! -s "${dest}" ]]; then
        printf 'FAIL: init-config did not create non-empty file: %s\n' "${dest}" >&2
        return 1
    fi

    if ! grep -qF 'port = 8080' "${dest}" || \
       ! grep -qF 'type = "docker"' "${dest}" || \
       ! grep -qF 'type = "sqlite"' "${dest}" || \
       ! grep -qF 'path = "~/.opensandbox/opensandbox.db"' "${dest}"; then
        printf 'FAIL: generated config missing expected docker/sqlite settings: %s\n' "${dest}" >&2
        return 1
    fi

    printf 'PASS: init-config wrote readable docker example config\n'
}

test_persistence_dir() {
    local probe="${DATA_DIR}/.write-probe-$$" readback

    if [[ ! -d "${DATA_DIR}" ]]; then
        printf 'FAIL: persistent data directory missing: %s\n' "${DATA_DIR}" >&2
        return 1
    fi

    if ! printf 'opensandbox-persist-probe' > "${probe}"; then
        printf 'FAIL: data directory not writable: %s\n' "${DATA_DIR}" >&2
        return 1
    fi

    if ! readback="$(<"${probe}")"; then
        rm -f "${probe}"
        printf 'FAIL: cannot read back probe from %s\n' "${DATA_DIR}" >&2
        return 1
    fi

    if ! rm -f "${probe}"; then
        printf 'FAIL: cannot remove probe from %s\n' "${DATA_DIR}" >&2
        return 1
    fi

    if [[ "${readback}" != "opensandbox-persist-probe" ]]; then
        printf 'FAIL: data directory readback mismatch: <%s>\n' "${readback}" >&2
        return 1
    fi

    printf 'PASS: persistent data directory %s is writable and readable\n' "${DATA_DIR}"
}

test_service_core() {
    local health="" version_body="" sandboxes_body="" snapshots_body="" i ready=0

    cat > "${WORK_DIR}/fake_docker.py" <<'PY'
import json
import sys
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer


class Handler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.0"

    def log_message(self, fmt, *args):
        return

    def _send_bytes(self, code, body, content_type):
        self.send_response(code)
        self.send_header("Content-Type", content_type)
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Api-Version", "1.44")
        self.end_headers()
        self.wfile.write(body)

    def _send_json(self, code, payload):
        self._send_bytes(code, json.dumps(payload).encode("utf-8"), "application/json")

    def do_GET(self):
        path = self.path.split("?", 1)[0]
        if path == "/version":
            self._send_json(200, {
                "ApiVersion": "1.44",
                "Version": "24.0.0",
                "MinAPIVersion": "1.24",
            })
        elif path == "/_ping":
            self._send_bytes(200, b"OK", "text/plain")
        elif path.endswith("/containers/json"):
            self._send_json(200, [])
        elif path.endswith("/images/json"):
            self._send_json(200, [])
        elif path == "/info" or path.endswith("/info"):
            self._send_json(200, {"Runtimes": {}})
        else:
            self._send_json(200, {})

    def do_POST(self):
        length = int(self.headers.get("Content-Length", "0") or "0")
        if length:
            self.rfile.read(length)
        self._send_json(200, {})

    def do_DELETE(self):
        self._send_json(200, {})


server = ThreadingHTTPServer(("127.0.0.1", int(sys.argv[1])), Handler)
print("READY", flush=True)
server.serve_forever()
PY

    python3 "${WORK_DIR}/fake_docker.py" "${DOCKER_PORT}" \
        > "${WORK_DIR}/docker.log" 2>&1 &
    DOCKER_PID=$!

    for ((i = 0; i < 50; i++)); do
        if grep -q '^READY$' "${WORK_DIR}/docker.log" 2>/dev/null; then
            break
        fi
        if ! kill -0 "${DOCKER_PID}" 2>/dev/null; then
            printf 'FAIL: fake Docker API server exited early\n' >&2
            cat "${WORK_DIR}/docker.log" >&2
            return 1
        fi
        sleep 0.1
    done
    if ! grep -q '^READY$' "${WORK_DIR}/docker.log" 2>/dev/null; then
        printf 'FAIL: fake Docker API server did not become ready\n' >&2
        cat "${WORK_DIR}/docker.log" >&2
        return 1
    fi

    (
        export DOCKER_HOST="tcp://127.0.0.1:${DOCKER_PORT}"
        export OPENSANDBOX_INSECURE_SERVER=YES
        unset DOCKER_TLS_VERIFY DOCKER_CERT_PATH
        exec "${BINARY}" --config "${CONFIG_PATH}"
    ) > "${WORK_DIR}/server.log" 2>&1 &
    SERVER_PID=$!

    for ((i = 0; i < 60; i++)); do
        if health="$(http_get "http://${SERVER_HOST}:${SERVER_PORT}/health" 2>/dev/null)"; then
            ready=1
            break
        fi
        health=""
        if ! kill -0 "${SERVER_PID}" 2>/dev/null; then
            printf 'FAIL: opensandbox-server exited before becoming ready\n' >&2
            tail -n 100 "${WORK_DIR}/server.log" >&2
            return 1
        fi
        sleep 1
    done
    if [[ "${ready}" -ne 1 ]]; then
        printf 'FAIL: opensandbox-server did not become ready on port %s\n' "${SERVER_PORT}" >&2
        tail -n 100 "${WORK_DIR}/server.log" >&2
        return 1
    fi

    if ! python3 - "${health}" <<'PY'
import json
import sys

data = json.loads(sys.argv[1])
if data != {"status": "healthy"}:
    raise SystemExit(f"unexpected /health payload: {data!r}")
PY
    then
        printf 'FAIL: /health response mismatch: %s\n' "${health}" >&2
        return 1
    fi

    if ! version_body="$(http_get "http://${SERVER_HOST}:${SERVER_PORT}/version" 2>/dev/null)"; then
        printf 'FAIL: GET /version failed\n' >&2
        return 1
    fi
    if ! python3 - "${EXPECTED_VERSION}" "${version_body}" <<'PY'
import json
import sys

expected = sys.argv[1]
data = json.loads(sys.argv[2])
if set(data.keys()) != {"version"}:
    raise SystemExit(f"unexpected /version keys: {sorted(data)}")
if data.get("version") != expected:
    raise SystemExit(
        f"version mismatch: expected=<{expected}> actual=<{data.get('version')}>"
    )
PY
    then
        printf 'FAIL: /version response mismatch: %s\n' "${version_body}" >&2
        return 1
    fi

    if ! sandboxes_body="$(http_get "http://${SERVER_HOST}:${SERVER_PORT}/v1/sandboxes?page=1&pageSize=10" 2>/dev/null)"; then
        printf 'FAIL: GET /v1/sandboxes failed\n' >&2
        return 1
    fi
    if ! python3 - "${sandboxes_body}" <<'PY'
import json
import sys

data = json.loads(sys.argv[1])
if data.get("items") != []:
    raise SystemExit(f"unexpected sandbox items: {data.get('items')!r}")
pagination = data.get("pagination") or {}
expected = {
    "page": 1,
    "pageSize": 10,
    "totalItems": 0,
    "totalPages": 0,
    "hasNextPage": False,
}
for key, value in expected.items():
    if pagination.get(key) != value:
        raise SystemExit(
            f"unexpected sandbox pagination {key}: {pagination.get(key)!r}"
        )
PY
    then
        printf 'FAIL: /v1/sandboxes response mismatch: %s\n' "${sandboxes_body}" >&2
        return 1
    fi

    if ! snapshots_body="$(http_get "http://${SERVER_HOST}:${SERVER_PORT}/v1/snapshots?page=1&pageSize=20" 2>/dev/null)"; then
        printf 'FAIL: GET /v1/snapshots failed\n' >&2
        return 1
    fi
    if ! python3 - "${snapshots_body}" <<'PY'
import json
import sys

data = json.loads(sys.argv[1])
if data.get("items") != []:
    raise SystemExit(f"unexpected snapshot items: {data.get('items')!r}")
pagination = data.get("pagination") or {}
expected = {
    "page": 1,
    "pageSize": 20,
    "totalItems": 0,
    "totalPages": 0,
    "hasNextPage": False,
}
for key, value in expected.items():
    if pagination.get(key) != value:
        raise SystemExit(
            f"unexpected snapshot pagination {key}: {pagination.get(key)!r}"
        )
PY
    then
        printf 'FAIL: /v1/snapshots response mismatch: %s\n' "${snapshots_body}" >&2
        return 1
    fi

    if [[ ! -f "${STORE_DB}" ]]; then
        printf 'FAIL: SQLite store was not created at %s\n' "${STORE_DB}" >&2
        return 1
    fi
    if ! python3 - "${STORE_DB}" <<'PY'
import sqlite3
import sys

conn = sqlite3.connect(sys.argv[1])
try:
    row = conn.execute(
        "SELECT name FROM sqlite_master WHERE type='table' AND name='snapshots'"
    ).fetchone()
    if row is None:
        raise SystemExit("snapshots table missing from SQLite store")
    count = conn.execute("SELECT COUNT(*) FROM snapshots").fetchone()[0]
    if count != 0:
        raise SystemExit(f"unexpected snapshot row count: {count}")
finally:
    conn.close()
PY
    then
        printf 'FAIL: SQLite store at %s is not initialized correctly\n' "${STORE_DB}" >&2
        return 1
    fi

    printf 'PASS: service health, exact /version, sandbox list, snapshot list and SQLite store\n'
}

main() {
    local failures=0

    WORK_DIR="$(mktemp -d)"

    if ! test_identity_and_binary; then
        failures=$((failures + 1))
    fi
    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_init_config; then
        failures=$((failures + 1))
    fi
    if ! test_persistence_dir; then
        failures=$((failures + 1))
    fi
    if ! test_service_core; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
