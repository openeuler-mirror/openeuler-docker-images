#!/bin/bash
set -o pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

APP_PORT=8000
QDRANT_PORT=16333
WORK_DIR=""
APP_PID=""
QDRANT_PID=""

cleanup() {
    local pid
    for pid in "$APP_PID" "$QDRANT_PID"; do
        if [[ -n "$pid" ]] && kill -0 "$pid" 2>/dev/null; then
            if ! kill "$pid" 2>/dev/null; then :; fi
            if ! wait "$pid" 2>/dev/null; then :; fi
        fi
    done
    if [[ -n "$WORK_DIR" && -d "$WORK_DIR" ]]; then
        rm -rf "$WORK_DIR"
    fi
}
trap cleanup EXIT

test_version() {
    local output

    if ! output="$(python3 -c 'import memos; print(memos.__version__)' 2>/dev/null | tail -n 1)"; then
        printf 'FAIL: failed to import memos and read its version\n' >&2
        return 1
    fi

    if [[ "$output" != "$EXPECTED_VERSION" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "$EXPECTED_VERSION" "$output" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "$output"
}

test_identity_and_app_dir() {
    local current_user uid probe readback

    current_user="$(id -un)"
    if [[ "$current_user" != "memos" ]]; then
        printf 'FAIL: expected runtime user memos, got <%s>\n' "$current_user" >&2
        return 1
    fi

    uid="$(id -u)"
    if [[ "$uid" == "0" ]]; then
        printf 'FAIL: expected non-root runtime user, got uid 0\n' >&2
        return 1
    fi

    probe="/app/.memos-write-probe-$$"
    if ! printf 'memos-write-probe' > "$probe"; then
        printf 'FAIL: cannot write to /app as %s\n' "$current_user" >&2
        return 1
    fi
    if ! readback="$(<"$probe")"; then
        printf 'FAIL: cannot read back %s\n' "$probe" >&2
        return 1
    fi
    if ! rm -f "$probe"; then
        printf 'FAIL: cannot remove %s\n' "$probe" >&2
        return 1
    fi
    if [[ "$readback" != "memos-write-probe" ]]; then
        printf 'FAIL: /app write/read mismatch: <%s>\n' "$readback" >&2
        return 1
    fi

    printf 'PASS: runtime identity memos and /app writable\n'
}

test_service() {
    local downloads="${WORK_DIR}/downloads"
    local hf_hub="${WORK_DIR}/hf/hub"
    local commit="0000000000000000000000000000000000000000"
    local health="" download_content="" cube_response="" i ready=0

    mkdir -p "$downloads"
    printf 'memos-static-readback-ok' > "${downloads}/probe.txt"

    mkdir -p "${hf_hub}/models--gpt2/refs" "${hf_hub}/models--gpt2/snapshots/${commit}"
    printf '%s\n' "$commit" > "${hf_hub}/models--gpt2/refs/main"
    cat > "${hf_hub}/models--gpt2/snapshots/${commit}/tokenizer.json" <<'JSON'
{
  "version": "1.0",
  "truncation": null,
  "padding": null,
  "added_tokens": [],
  "normalizer": null,
  "pre_tokenizer": {"type": "Whitespace"},
  "post_processor": null,
  "decoder": null,
  "model": {
    "type": "WordLevel",
    "vocab": {"[UNK]": 0},
    "unk_token": "[UNK]"
  }
}
JSON

    cat > "${WORK_DIR}/fake_qdrant.py" <<'PY'
import json
import sys

from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer


class Handler(BaseHTTPRequestHandler):
    def log_message(self, fmt, *args):
        return

    def _send_json(self, code, payload):
        body = json.dumps(payload).encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        if self.path == "/":
            self._send_json(200, {"title": "qdrant", "version": "1.14.3"})
        elif self.path.startswith("/collections/"):
            self._send_json(404, {"status": {"error": "Not found"}, "time": 0.0})
        else:
            self._send_json(200, {"result": {}, "status": "ok", "time": 0.0})

    def do_PUT(self):
        length = int(self.headers.get("Content-Length", "0"))
        if length:
            self.rfile.read(length)
        if "/index" in self.path:
            self._send_json(
                200,
                {
                    "result": {"operation_id": 1, "status": "completed"},
                    "status": "ok",
                    "time": 0.0,
                },
            )
        else:
            self._send_json(200, {"result": True, "status": "ok", "time": 0.0})

    def do_POST(self):
        length = int(self.headers.get("Content-Length", "0"))
        if length:
            self.rfile.read(length)
        self._send_json(200, {"result": True, "status": "ok", "time": 0.0})


ThreadingHTTPServer(("127.0.0.1", int(sys.argv[1])), Handler).serve_forever()
PY

    python3 "${WORK_DIR}/fake_qdrant.py" "$QDRANT_PORT" > "${WORK_DIR}/qdrant.log" 2>&1 &
    QDRANT_PID=$!
    for ((i = 0; i < 30; i++)); do
        if curl -fsS --max-time 1 "http://127.0.0.1:${QDRANT_PORT}/" >/dev/null 2>&1; then
            ready=1
            break
        fi
        if ! kill -0 "$QDRANT_PID" 2>/dev/null; then
            printf 'FAIL: fake qdrant dependency exited early\n' >&2
            return 1
        fi
        sleep 1
    done
    if [[ "$ready" -ne 1 ]]; then
        printf 'FAIL: fake qdrant dependency did not become ready\n' >&2
        return 1
    fi

    (
        cd /app
        export PYTHONPATH=/app/src
        export HF_HOME="${WORK_DIR}/hf"
        export HF_HUB_CACHE="${hf_hub}"
        export HF_HUB_OFFLINE=1
        export TRANSFORMERS_OFFLINE=1
        export FILE_LOCAL_PATH="${downloads}"
        export API_SCHEDULER_ON=false
        export MOS_SCHEDULER_ENABLE_PARALLEL_DISPATCH=false
        export ENABLE_INTERNET=false
        export QDRANT_HOST=127.0.0.1
        export QDRANT_PORT="${QDRANT_PORT}"
        export NEO4J_URI="bolt://127.0.0.1:17687"
        export OPENAI_API_KEY=test-key
        export OPENAI_API_BASE="http://127.0.0.1:9/v1"
        export MEMRADER_MODEL=gpt-4o-mini
        export MEMRADER_API_KEY=test-key
        export MEMRADER_API_BASE="http://127.0.0.1:9/v1"
        export OLLAMA_API_BASE="http://127.0.0.1:9"
        export MOS_RERANKER_BACKEND=cosine_local
        export MOS_FEEDBACK_RERANKER_BACKEND=cosine_local
        exec python3 -m uvicorn memos.api.server_api:app --host 127.0.0.1 --port "${APP_PORT}"
    ) > "${WORK_DIR}/app.log" 2>&1 &
    APP_PID=$!

    for ((i = 0; i < 120; i++)); do
        if health="$(curl -fsS --max-time 2 "http://127.0.0.1:${APP_PORT}/health" 2>/dev/null)"; then
            break
        fi
        health=""
        if ! kill -0 "$APP_PID" 2>/dev/null; then
            printf 'FAIL: MemOS server exited before becoming ready\n' >&2
            tail -n 100 "${WORK_DIR}/app.log" >&2
            return 1
        fi
        sleep 1
    done
    if [[ -z "$health" ]]; then
        printf 'FAIL: MemOS server did not become ready\n' >&2
        tail -n 100 "${WORK_DIR}/app.log" >&2
        return 1
    fi

    if ! printf '%s' "$health" | python3 -c '
import json
import sys

data = json.load(sys.stdin)
if data.get("status") != "healthy":
    raise SystemExit("unexpected status: %r" % (data,))
if data.get("service") != "memos":
    raise SystemExit("unexpected service: %r" % (data,))
if data.get("version") != "1.0.1":
    raise SystemExit("unexpected version: %r" % (data,))
'; then
        printf 'FAIL: /health response mismatch: %s\n' "$health" >&2
        return 1
    fi

    if ! download_content="$(curl -fsS --max-time 5 "http://127.0.0.1:${APP_PORT}/download/probe.txt")"; then
        printf 'FAIL: GET /download/probe.txt failed\n' >&2
        return 1
    fi
    if [[ "$download_content" != "memos-static-readback-ok" ]]; then
        printf 'FAIL: /download content mismatch: <%s>\n' "$download_content" >&2
        return 1
    fi

    if ! cube_response="$(curl -fsS --max-time 10 -X POST "http://127.0.0.1:${APP_PORT}/product/create_cube" \
        -H 'Content-Type: application/json' \
        --data '{"cube_name":"memos-test-cube","owner_id":"root","cube_id":"memos-test-cube-001"}')"; then
        printf 'FAIL: POST /product/create_cube failed\n' >&2
        return 1
    fi

    if ! printf '%s' "$cube_response" | python3 -c '
import json
import sys

data = json.load(sys.stdin)
if data.get("code") != 200:
    raise SystemExit("unexpected code: %r" % (data,))
if data.get("message") != "Cube created successfully":
    raise SystemExit("unexpected message: %r" % (data,))
payload = data.get("data") or {}
if payload.get("cube_id") != "memos-test-cube-001":
    raise SystemExit("unexpected cube_id: %r" % (data,))
if payload.get("cube_name") != "memos-test-cube":
    raise SystemExit("unexpected cube_name: %r" % (data,))
if payload.get("owner_id") != "root":
    raise SystemExit("unexpected owner_id: %r" % (data,))
'; then
        printf 'FAIL: create_cube response mismatch: %s\n' "$cube_response" >&2
        return 1
    fi

    if ! python3 - <<'PY'
import os
import pwd

from memos.mem_user.user_manager import UserManager

manager = UserManager()
try:
    db_path = os.path.abspath(manager.db_path)
    if db_path != "/app/.memos/memos_users.db":
        raise SystemExit(f"unexpected user db path: {db_path}")
    owner = pwd.getpwuid(os.stat(db_path).st_uid).pw_name
    if owner != "memos":
        raise SystemExit(f"unexpected user db owner: {owner}")
    cube = manager.get_cube("memos-test-cube-001")
    if cube is None:
        raise SystemExit("cube was not persisted")
    if cube.cube_name != "memos-test-cube":
        raise SystemExit(f"unexpected persisted cube_name: {cube.cube_name}")
    if cube.owner_id != "root":
        raise SystemExit(f"unexpected persisted owner_id: {cube.owner_id}")
finally:
    manager.close()
PY
    then
        printf 'FAIL: persisted cube readback failed\n' >&2
        return 1
    fi

    printf 'PASS: MemOS REST API health, download readback, cube create and persistence\n'
}

main() {
    local failures=0

    cd /app
    WORK_DIR="$(mktemp -d)"

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_identity_and_app_dir; then
        failures=$((failures + 1))
    fi
    if ! test_service; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "$failures" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
