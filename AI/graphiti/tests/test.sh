#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

PYTHON="/opt/venv/bin/python"
APP_DIR="/app/mcp"
SERVER_SOURCE="${APP_DIR}/src/graphiti_mcp_server.py"
PROBE_DIR=""
SERVER_PID=""
SERVER_DIR=""

cleanup() {
    if [ -n "${SERVER_PID}" ]; then
        kill "${SERVER_PID}" 2>/dev/null || true
        wait "${SERVER_PID}" 2>/dev/null || true
    fi
    if [ -n "${SERVER_DIR}" ] && [ -d "${SERVER_DIR}" ]; then
        rm -rf "${SERVER_DIR}"
    fi
    if [ -n "${PROBE_DIR}" ] && [ -d "${PROBE_DIR}" ]; then
        rm -rf "${PROBE_DIR}"
    fi
}
trap cleanup EXIT

test_runtime_identity() {
    local user probe_file value

    if [ ! -x "${PYTHON}" ]; then
        printf 'FAIL: venv python not found: %s\n' "${PYTHON}" >&2
        return 1
    fi

    if ! user="$(id -un 2>&1)"; then
        printf 'FAIL: could not determine runtime user: %s\n' "${user}" >&2
        return 1
    fi
    if [[ "${user}" != "graphiti" ]]; then
        printf 'FAIL: runtime user mismatch: expected=<graphiti> actual=<%s>\n' "${user}" >&2
        return 1
    fi

    if [ ! -r "${SERVER_SOURCE}" ] || [ ! -r "${APP_DIR}/config/config.yaml" ]; then
        printf 'FAIL: application files are not readable under %s\n' "${APP_DIR}" >&2
        return 1
    fi

    if ! PROBE_DIR="$(mktemp -d /app/.oe-graphiti-test.XXXXXX 2>&1)"; then
        printf 'FAIL: application directory /app is not writable by %s: %s\n' \
            "${user}" "${PROBE_DIR}" >&2
        return 1
    fi
    probe_file="${PROBE_DIR}/probe.txt"
    if ! printf 'graphiti-write-probe' > "${probe_file}"; then
        printf 'FAIL: could not write probe file under /app\n' >&2
        return 1
    fi
    if ! value="$(cat "${probe_file}" 2>&1)"; then
        printf 'FAIL: could not read probe file under /app: %s\n' "${value}" >&2
        return 1
    fi
    if [[ "${value}" != "graphiti-write-probe" ]]; then
        printf 'FAIL: probe readback mismatch: expected=<graphiti-write-probe> actual=<%s>\n' \
            "${value}" >&2
        return 1
    fi
    rm -rf "${PROBE_DIR}"
    PROBE_DIR=""

    printf 'PASS: runtime identity %s and writable /app data path\n' "${user}"
}

test_version() {
    local output rc actual_version actual_core actual_sha

    if output="$("${PYTHON}" - "${SERVER_SOURCE}" <<'PY'
import hashlib
import importlib.metadata
import sys

server_source = sys.argv[1]

releases = {
    "95a1cb612124cd97351a20f3e1517c223d4fa848d19812f23e97c115621bdaa1": {
        "version": "2.0.0",
        "graphiti_core": "1.0.1",
    },
}

with open(server_source, "rb") as handle:
    actual_sha = hashlib.sha256(handle.read()).hexdigest()

record = releases.get(actual_sha)
if record is None:
    raise SystemExit(
        f"unrecognized graphiti MCP server source: sha256=<{actual_sha}>"
    )

actual_core = importlib.metadata.version("graphiti-core")
if actual_core != record["graphiti_core"]:
    raise SystemExit(
        "graphiti-core version mismatch: "
        f"expected=<{record['graphiti_core']}> actual=<{actual_core}>"
    )

print(f"{record['version']} {actual_core} {actual_sha[:12]}")
PY
)"; then
        read -r actual_version actual_core actual_sha <<<"${output}"
        if [ "${actual_version}" != "${EXPECTED_VERSION}" ]; then
            printf 'FAIL: graphiti version mismatch: expected=<%s> actual=<%s>\n' \
                "${EXPECTED_VERSION}" "${actual_version}" >&2
            return 1
        fi
        printf 'PASS: exact release %s (graphiti-core %s, source %s)\n' \
            "${actual_version}" "${actual_core}" "${actual_sha}"
    else
        rc=$?
        printf 'FAIL: version verification exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi
}

start_test_server() {
    local launcher

    if ! SERVER_DIR="$(mktemp -d "${TMPDIR:-/tmp}/graphiti-server-test.XXXXXX" 2>&1)"; then
        printf 'FAIL: could not create test server directory: %s\n' "${SERVER_DIR}" >&2
        return 1
    fi
    launcher="${SERVER_DIR}/serve.py"
    cat > "${launcher}" <<'PY'
import asyncio
import os
import sys

sys.path.insert(0, "/app/mcp/src")
os.environ.setdefault("CONFIG_PATH", "/app/mcp/config/config.yaml")

from graphiti_mcp_server import mcp

asyncio.run(mcp.run_streamable_http_async(host="127.0.0.1", port=8000))
PY
    "${PYTHON}" "${launcher}" >"${SERVER_DIR}/server.log" 2>&1 &
    SERVER_PID=$!
    printf 'PASS: started Graphiti MCP server test process (pid %s)\n' "${SERVER_PID}"
}

test_health_endpoint() {
    local output rc

    if output="$("${PYTHON}" - <<'PY'
import json
import sys
import time
import urllib.request

url = "http://127.0.0.1:8000/health"
deadline = time.time() + 30
last_exc = None
while time.time() < deadline:
    try:
        with urllib.request.urlopen(url, timeout=5) as response:
            status = response.status
            content_type = response.headers.get("Content-Type", "")
            body = response.read()
        break
    except Exception as exc:
        last_exc = exc
        time.sleep(0.5)
else:
    raise SystemExit(f"GET {url} failed: {last_exc}")

if status != 200:
    raise SystemExit(
        f"health status mismatch: expected=<200> actual=<{status}> body=<{body!r}>"
    )

if not content_type.startswith("application/json"):
    raise SystemExit(f"unexpected health content-type: {content_type!r}")

try:
    payload = json.loads(body.decode("utf-8"))
except Exception as exc:
    raise SystemExit(f"health body is not valid JSON: {body!r} ({exc})")

expected_payload = {"status": "healthy", "service": "graphiti-mcp"}
if payload != expected_payload:
    raise SystemExit(
        f"health payload mismatch: expected=<{expected_payload!r}> actual=<{payload!r}>"
    )

print(json.dumps(payload, sort_keys=True))
PY
)"; then
        printf 'PASS: live GET /health returned %s\n' "${output}"
    else
        rc=$?
        printf 'FAIL: health endpoint check exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi
}

test_mcp_tool_registry() {
    local output rc

    if output="$("${PYTHON}" - <<'PY'
import asyncio
import sys

from mcp import Client

EXPECTED_TOOLS = sorted(
    [
        "add_memory",
        "search_nodes",
        "search_memory_facts",
        "delete_entity_edge",
        "delete_episode",
        "get_entity_edge",
        "get_episodes",
        "summarize_saga",
        "build_communities",
        "add_triplet",
        "get_episode_entities",
        "clear_graph",
        "get_status",
    ]
)


async def fetch_tools():
    async with Client(
        "http://127.0.0.1:8000/mcp",
        mode="legacy",
        read_timeout_seconds=15.0,
    ) as client:
        result = await client.list_tools()
        return sorted(tool.name for tool in result.tools)


try:
    actual = asyncio.run(asyncio.wait_for(fetch_tools(), timeout=30))
except Exception as exc:
    raise SystemExit(f"MCP streamable HTTP request to /mcp failed: {exc}")

if actual != EXPECTED_TOOLS:
    raise SystemExit(
        f"registered MCP tools mismatch: expected=<{EXPECTED_TOOLS}> actual=<{actual}>"
    )

print(f"{len(actual)} tools: {', '.join(actual)}")
PY
)"; then
        printf 'PASS: live MCP tools/list returned %s\n' "${output}"
    else
        rc=$?
        printf 'FAIL: MCP tool registry check exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi
}

test_configuration_loading() {
    local output rc

    if output="$("${PYTHON}" - <<'PY'
import os
import sys

sys.path.insert(0, "/app/mcp/src")
os.environ["CONFIG_PATH"] = "/app/mcp/config/config.yaml"

from config.schema import GraphitiConfig

config = GraphitiConfig()
checks = {
    "server.transport": (config.server.transport, "http"),
    "server.host": (config.server.host, "0.0.0.0"),
    "server.port": (config.server.port, 8000),
    "llm.provider": (config.llm.provider, "openai"),
    "embedder.provider": (config.embedder.provider, "openai"),
    "database.provider": (config.database.provider, "falkordb"),
    "graphiti.entity_types": (len(config.graphiti.entity_types), 10),
}
for name, (actual, expected) in checks.items():
    if actual != expected:
        raise SystemExit(
            f"config mismatch for {name}: expected=<{expected!r}> actual=<{actual!r}>"
        )

print(
    "transport={transport} host={host} port={port} db={db} entity_types={entities}".format(
        transport=config.server.transport,
        host=config.server.host,
        port=config.server.port,
        db=config.database.provider,
        entities=len(config.graphiti.entity_types),
    )
)
PY
)"; then
        printf 'PASS: YAML and environment configuration loaded: %s\n' "${output}"
    else
        rc=$?
        printf 'FAIL: configuration loading check exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi
}

main() {
    local failures=0

    if ! test_runtime_identity; then
        failures=$((failures + 1))
    fi
    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! start_test_server; then
        failures=$((failures + 1))
    fi
    if ! test_health_endpoint; then
        failures=$((failures + 1))
    fi
    if ! test_mcp_tool_registry; then
        failures=$((failures + 1))
    fi
    if ! test_configuration_loading; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
