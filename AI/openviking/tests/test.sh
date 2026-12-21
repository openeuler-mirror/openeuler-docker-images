#!/bin/bash

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WORKDIR=""
SERVER_PID=""

cleanup() {
    if [ -n "${SERVER_PID}" ] && kill -0 "${SERVER_PID}" 2>/dev/null; then
        kill "${SERVER_PID}" 2>/dev/null
        local i
        for ((i = 0; i < 10; i++)); do
            if ! kill -0 "${SERVER_PID}" 2>/dev/null; then
                break
            fi
            sleep 1
        done
        if kill -0 "${SERVER_PID}" 2>/dev/null; then
            kill -9 "${SERVER_PID}" 2>/dev/null
        fi
        wait "${SERVER_PID}" 2>/dev/null
    fi
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

test_package_version() {
    local out
    out="$(python3 -c 'import importlib.metadata as m; print(m.version("openviking"))' 2>&1 || true)"
    if [ "${out}" = "${EXPECTED_VERSION}" ]; then
        echo "PASS: openviking package metadata reports version ${EXPECTED_VERSION}"
        return 0
    fi
    echo "FAIL: expected openviking version ${EXPECTED_VERSION}, got '${out}'"
    return 1
}

test_server_version() {
    local out line
    out="$(openviking-server --version 2>&1 || true)"
    line="$(printf '%s\n' "${out}" | grep '^openviking-server ' | tail -n 1)"
    if [ "${line}" = "openviking-server ${EXPECTED_VERSION}" ]; then
        echo "PASS: openviking-server --version reports ${EXPECTED_VERSION}"
        return 0
    fi
    echo "FAIL: expected 'openviking-server ${EXPECTED_VERSION}', got '${line}'"
    return 1
}

test_service_roundtrip() {
    local cfg="${WORKDIR}/ov.conf"
    local ready=0
    local result
    local i

    mkdir -p "${WORKDIR}/data"
    cat > "${cfg}" <<EOF
{
  "server": {
    "host": "127.0.0.1",
    "port": 1933
  },
  "storage": {
    "workspace": "${WORKDIR}/data"
  },
  "embedding": {
    "dense": {
      "provider": "openai",
      "model": "dummy-embed",
      "api_key": "test-key",
      "api_base": "http://127.0.0.1:9/v1",
      "dimension": 8,
      "input": "text"
    }
  },
  "vlm": {
    "provider": "openai",
    "model": "dummy-vlm",
    "api_key": "test-key",
    "api_base": "http://127.0.0.1:9/v1"
  },
  "auto_generate_l0": false,
  "auto_generate_l1": false,
  "encryption": {
    "enabled": false
  },
  "usage_audit": {
    "enabled": false
  },
  "telemetry": {
    "enabled": false
  },
  "log": {
    "level": "INFO",
    "output": "stderr"
  }
}
EOF

    ( cd "${WORKDIR}" && exec openviking-server --config "${cfg}" ) > "${WORKDIR}/server.log" 2>&1 &
    SERVER_PID=$!

    for ((i = 0; i < 30; i++)); do
        if ! kill -0 "${SERVER_PID}" 2>/dev/null; then
            break
        fi
        if python3 - <<'PY' >/dev/null 2>&1
import json
import sys
import urllib.request

try:
    with urllib.request.urlopen("http://127.0.0.1:1933/ready", timeout=1) as resp:
        data = json.loads(resp.read().decode("utf-8"))
        if resp.status == 200 and data.get("status") == "ready":
            sys.exit(0)
except Exception:
    pass
sys.exit(1)
PY
        then
            ready=1
            break
        fi
        sleep 1
    done

    if [ "${ready}" -ne 1 ]; then
        echo "FAIL: openviking-server did not become ready on port 1933 within timeout"
        return 1
    fi

    result="$(python3 - <<'PY' 2>&1 || true
import json
import os
import sys
import urllib.parse
import urllib.request

base = "http://127.0.0.1:1933"
expected = os.environ.get("EXPECTED_VERSION", "")
marker = "openviking-e2e-readback-ok"


def request(path, payload=None):
    data = None
    headers = {}
    if payload is not None:
        data = json.dumps(payload).encode("utf-8")
        headers["Content-Type"] = "application/json"
    req = urllib.request.Request(
        base + path,
        data=data,
        headers=headers,
        method="POST" if payload is not None else "GET",
    )
    with urllib.request.urlopen(req, timeout=20) as resp:
        return resp.status, json.loads(resp.read().decode("utf-8"))


try:
    status, health = request("/health")
    if status != 200 or health.get("status") != "ok" or health.get("version") != expected:
        print(f"health mismatch status={status} version={health.get('version')}")
        sys.exit(1)

    status, mkdir_body = request("/api/v1/fs/mkdir", {"uri": "viking://resources/ovtest"})
    if status != 200 or mkdir_body.get("status") != "ok":
        print(f"mkdir failed status={status} status_field={mkdir_body.get('status')}")
        sys.exit(1)

    status, write_body = request(
        "/api/v1/content/write",
        {
            "uri": "viking://resources/ovtest/probe.txt",
            "content": marker,
            "wait": False,
            "defer_processing": True,
        },
    )
    if status != 200 or write_body.get("status") != "ok":
        print(f"write failed status={status} status_field={write_body.get('status')}")
        sys.exit(1)

    query = urllib.parse.urlencode(
        {"uri": "viking://resources/ovtest/probe.txt", "raw": "true"}
    )
    status, read_body = request("/api/v1/content/read?" + query)
    if (
        status != 200
        or read_body.get("status") != "ok"
        or read_body.get("result") != marker
    ):
        print(
            f"read mismatch status={status} result={read_body.get('result')!r}"
        )
        sys.exit(1)

    print("ok")
except Exception as exc:
    print(f"request error: {type(exc).__name__}: {exc}")
    sys.exit(1)
PY
)"

    if [ "${result}" = "ok" ]; then
        echo "PASS: server health, filesystem mkdir, content write and readback on port 1933"
        return 0
    fi
    echo "FAIL: service roundtrip failed: ${result}"
    return 1
}

main() {
    local failures=0

    WORKDIR="$(mktemp -d)"

    test_package_version || failures=$((failures + 1))
    test_server_version || failures=$((failures + 1))
    test_service_roundtrip || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        echo "ALL_TESTS_PASSED"
        return 0
    fi
    echo "TESTS_FAILED: ${failures} failure(s)"
    return 1
}

main "$@"
