#!/bin/bash

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WORKDIR=""
SERVER_PID=""

stop_server() {
    if [ -n "${SERVER_PID}" ] && kill -0 "${SERVER_PID}" 2>/dev/null; then
        kill "${SERVER_PID}" 2>/dev/null
        local i=0
        while [ "${i}" -lt 20 ]; do
            if ! kill -0 "${SERVER_PID}" 2>/dev/null; then
                break
            fi
            sleep 0.2
            i=$((i + 1))
        done
        if kill -0 "${SERVER_PID}" 2>/dev/null; then
            kill -9 "${SERVER_PID}" 2>/dev/null
        fi
        wait "${SERVER_PID}" 2>/dev/null
    fi
    SERVER_PID=""
}

cleanup() {
    stop_server
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

test_version_metadata() {
    local out rc

    out="$(python3 -c 'import importlib.metadata as m; print(m.version("openviking"))' 2>&1)"
    rc=$?
    if [ "${rc}" -ne 0 ]; then
        out="${out//$'\n'/ }"
        printf 'FAIL: openviking package metadata query failed (rc=%s): %s\n' "${rc}" "${out}"
        return 1
    fi
    if [ "${out}" != "${EXPECTED_VERSION}" ]; then
        out="${out//$'\n'/ }"
        printf 'FAIL: expected openviking package version %s, got %s\n' "${EXPECTED_VERSION}" "${out}"
        return 1
    fi
    printf 'PASS: openviking package metadata version is %s\n' "${out}"
    return 0
}

test_server_version() {
    local out rc line found

    out="$(openviking-server --version 2>&1)"
    rc=$?
    if [ "${rc}" -ne 0 ]; then
        out="${out//$'\n'/ }"
        printf 'FAIL: openviking-server --version exited %s: %s\n' "${rc}" "${out}"
        return 1
    fi

    found=""
    while IFS= read -r line; do
        case "${line}" in
            "openviking-server "*)
                found="${line}"
                ;;
        esac
    done <<< "${out}"

    if [ "${found}" != "openviking-server ${EXPECTED_VERSION}" ]; then
        printf 'FAIL: expected version line <openviking-server %s>, got <%s>\n' "${EXPECTED_VERSION}" "${found:-<none>}"
        return 1
    fi
    printf 'PASS: openviking-server --version reports %s\n' "${found}"
    return 0
}

test_server_http_roundtrip() {
    local out rc

    if ! command -v openviking-server >/dev/null 2>&1; then
        printf 'FAIL: openviking-server binary is not available\n'
        return 1
    fi

    WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/openviking-test.XXXXXX")"
    if [ -z "${WORKDIR}" ] || [ ! -d "${WORKDIR}" ]; then
        WORKDIR=""
        printf 'FAIL: could not create temporary work directory\n'
        return 1
    fi

    out="$(python3 - "${WORKDIR}" <<'PY'
import json
import sys

work = sys.argv[1]
config = {
    "enable_default_resources": False,
    "enable_watch_scheduler": False,
    "server": {
        "host": "127.0.0.1",
        "port": 1933,
        "auth_mode": "dev",
        "roles": ["api"],
    },
    "storage": {
        "workspace": work + "/data",
        "agfs": {"backend": "local"},
        "vectordb": {"backend": "local"},
    },
    "embedding": {
        "dense": {
            "provider": "openai",
            "model": "offline-embedding",
            "api_key": "unused-offline-key",
            "dimension": 2048,
        }
    },
    "vlm": {
        "provider": "openai",
        "model": "offline-vlm",
        "api_key": "unused-offline-key",
    },
}
with open(work + "/ov.conf", "w", encoding="utf-8") as handle:
    json.dump(config, handle)
PY
)"
    rc=$?
    if [ "${rc}" -ne 0 ]; then
        out="${out//$'\n'/ }"
        printf 'FAIL: could not write temporary ov.conf (rc=%s): %s\n' "${rc}" "${out}"
        return 1
    fi

    (
        cd "${WORKDIR}" && HOME="${WORKDIR}" exec openviking-server --config "${WORKDIR}/ov.conf" --host 127.0.0.1 --port 1933
    ) >"${WORKDIR}/server.log" 2>&1 &
    SERVER_PID=$!

    out="$(python3 - "${EXPECTED_VERSION}" <<'PY'
import json
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

BASE = "http://127.0.0.1:1933"
EXPECTED_VERSION = sys.argv[1]
CONTENT = "openviking-kunpeng-probe-content"
DIR_URI = "viking://resources/kunpeng-probe"
FILE_URI = DIR_URI + "/probe.txt"


def request(method, path, payload=None, params=None):
    url = BASE + path
    if params:
        url = url + "?" + urllib.parse.urlencode(params)
    data = None
    headers = {}
    if payload is not None:
        data = json.dumps(payload).encode("utf-8")
        headers["Content-Type"] = "application/json"
    req = urllib.request.Request(url, data=data, method=method, headers=headers)
    try:
        with urllib.request.urlopen(req, timeout=5) as resp:
            body = resp.read().decode("utf-8")
            return resp.status, json.loads(body)
    except urllib.error.HTTPError as exc:
        body = exc.read().decode("utf-8", errors="replace")
        raise RuntimeError(
            f"{method} {path} returned HTTP {exc.code}: {body[:300]}"
        ) from None


def wait_health():
    deadline = time.monotonic() + 30.0
    last_error = "no response"
    while time.monotonic() < deadline:
        try:
            status, body = request("GET", "/health")
        except Exception as exc:
            last_error = str(exc)
            time.sleep(0.25)
            continue
        if status == 200 and isinstance(body, dict) and body.get("status") == "ok":
            if body.get("healthy") is not True:
                raise RuntimeError(f"health reported unhealthy: {body}")
            version = body.get("version")
            if version != EXPECTED_VERSION:
                raise RuntimeError(
                    f"health version mismatch: expected={EXPECTED_VERSION} actual={version}"
                )
            return body
        last_error = f"unexpected health response: {status} {body}"
        time.sleep(0.25)
    raise RuntimeError(f"server did not become healthy within 30s: {last_error}")


try:
    wait_health()
    status, ready = request("GET", "/ready")
    if status != 200 or ready.get("status") != "ready":
        raise RuntimeError(f"readiness check failed: status={status} body={ready}")
    status, body = request("POST", "/api/v1/fs/mkdir", payload={"uri": DIR_URI})
    if status != 200 or body.get("status") != "ok":
        raise RuntimeError(f"mkdir failed: status={status} body={body}")
    status, body = request(
        "POST",
        "/api/v1/content/write",
        payload={
            "uri": FILE_URI,
            "content": CONTENT,
            "mode": "create",
            "wait": False,
            "defer_processing": True,
        },
    )
    if status != 200 or body.get("status") != "ok":
        raise RuntimeError(f"write failed: status={status} body={body}")
    status, body = request(
        "GET",
        "/api/v1/content/read",
        params={"uri": FILE_URI, "raw": "true"},
    )
    if status != 200 or body.get("status") != "ok" or body.get("result") != CONTENT:
        raise RuntimeError(f"readback mismatch: status={status} body={body}")
    status, body = request(
        "GET",
        "/api/v1/fs/ls",
        params={"uri": DIR_URI, "simple": "true"},
    )
    if (
        status != 200
        or body.get("status") != "ok"
        or FILE_URI not in (body.get("result") or [])
    ):
        raise RuntimeError(f"listing missing written file: status={status} body={body}")
    print("ok")
except Exception as exc:
    message = str(exc).replace("\n", " ")
    print("error: " + message[:800])
PY
)"
    rc=$?
    stop_server

    if [ "${rc}" -ne 0 ]; then
        out="${out//$'\n'/ }"
        printf 'FAIL: HTTP functional test command failed (rc=%s): %s\n' "${rc}" "${out}"
        return 1
    fi
    if [ "${out}" != "ok" ]; then
        out="${out//$'\n'/ }"
        printf 'FAIL: HTTP functional check failed: %s\n' "${out}"
        return 1
    fi
    printf 'PASS: server health, readiness, and viking filesystem write/read/list roundtrip succeeded\n'
    return 0
}

main() {
    local failures=0

    test_version_metadata || failures=$((failures + 1))
    test_server_version || failures=$((failures + 1))
    test_server_http_roundtrip || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"
