#!/bin/bash

# Upstream tag v0.8.0 packages AgentMoss with its internal version string
# (0.17.51 in __version__.py/pyproject.toml). Map the harness EXPECTED_VERSION
# (the release/tag version) to the pinned internal version so an internally
# consistent but different release cannot pass.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

EXPECTED_APP_VERSION=""
case "${EXPECTED_VERSION}" in
    0.8.0|1.0.0) EXPECTED_APP_VERSION="0.17.51" ;;
    *)
        printf 'FAIL: no pinned internal AgentMoss version mapping for expected release <%s>\n' \
            "${EXPECTED_VERSION}" >&2
        exit 1
        ;;
esac

PYTHON="python3"
APP_VERSION=""
TOKEN=""
HOST="127.0.0.1"
PORT="9090"
DATA_DIR="${AGENT_MOSS_DATA_DIR:-/home/agentmoss/.config/agentmoss}"
STATE_DIR="${AGENT_MOSS_STATE_DIR:-/home/agentmoss/.agentmoss}"
TOKEN_FILE="${DATA_DIR}/auth_token"
STATE_DB="${STATE_DIR}/stateful_chains.db"

WORKDIR="$(mktemp -d)" || exit 1
SERVER_PID=""
SERVER_LOG="${WORKDIR}/server.log"

cleanup() {
    if [[ -n "${SERVER_PID}" ]] && kill -0 "${SERVER_PID}" 2>/dev/null; then
        kill "${SERVER_PID}" 2>/dev/null
        wait "${SERVER_PID}" 2>/dev/null
    fi
    rm -rf "${WORKDIR}"
}
trap cleanup EXIT

test_version() {
    local out err_file="${WORKDIR}/version.err" rc dist_version

    if ! APP_VERSION="$("${PYTHON}" -c 'from agent_moss.__version__ import __version__; print(__version__)' 2>"${err_file}")"; then
        printf 'FAIL: cannot read agent_moss.__version__: %s\n' "$(cat "${err_file}")" >&2
        return 1
    fi
    if [[ -z "${APP_VERSION}" || "${APP_VERSION}" == *$'\n'* ]]; then
        printf 'FAIL: invalid application version: <%s>\n' "${APP_VERSION}" >&2
        return 1
    fi
    if [[ "${APP_VERSION}" != "${EXPECTED_APP_VERSION}" ]]; then
        printf 'FAIL: release %s must report internal version <%s>, got <%s>\n' \
            "${EXPECTED_VERSION}" "${EXPECTED_APP_VERSION}" "${APP_VERSION}" >&2
        return 1
    fi

    if ! dist_version="$("${PYTHON}" -c 'import importlib.metadata as m; print(m.version("agent-moss"))' 2>"${err_file}")"; then
        printf 'FAIL: cannot read agent-moss distribution metadata: %s\n' "$(cat "${err_file}")" >&2
        return 1
    fi
    if [[ "${dist_version}" != "${APP_VERSION}" ]]; then
        printf 'FAIL: package metadata version mismatch: module=<%s> dist=<%s>\n' \
            "${APP_VERSION}" "${dist_version}" >&2
        return 1
    fi

    if out="$("${PYTHON}" -m agent_moss.cli --version 2>"${err_file}")"; then
        rc=0
    else
        rc=$?
    fi
    if (( rc != 0 )); then
        printf 'FAIL: CLI --version exited %s: %s\n' "${rc}" "$(cat "${err_file}")" >&2
        return 1
    fi
    if [[ "${out}" != "agent-moss ${APP_VERSION}" ]]; then
        printf 'FAIL: CLI version mismatch: expected=<%s> actual=<%s>\n' \
            "agent-moss ${APP_VERSION}" "${out}" >&2
        return 1
    fi

    printf 'PASS: exact version: release %s -> internal %s\n' "${EXPECTED_VERSION}" "${APP_VERSION}"
}

test_runtime_identity_and_dirs() {
    local user uid dir owner probe="${DATA_DIR}/.write_probe_$$" content

    user="$(id -un)"
    uid="$(id -u)"
    if [[ "${user}" != "agentmoss" || "${uid}" == "0" ]]; then
        printf 'FAIL: expected non-root user agentmoss, got user=%s uid=%s\n' "${user}" "${uid}" >&2
        return 1
    fi

    for dir in "${DATA_DIR}" "${STATE_DIR}"; do
        if [[ ! -d "${dir}" ]]; then
            printf 'FAIL: required directory missing: %s\n' "${dir}" >&2
            return 1
        fi
        if [[ ! -w "${dir}" ]]; then
            printf 'FAIL: directory not writable by %s: %s\n' "${user}" "${dir}" >&2
            return 1
        fi
        owner="$(stat -c '%U' "${dir}")"
        if [[ "${owner}" != "agentmoss" ]]; then
            printf 'FAIL: directory owner mismatch: %s owner=%s\n' "${dir}" "${owner}" >&2
            return 1
        fi
    done

    printf 'agentmoss-write-check\n' > "${probe}"
    content="$(cat "${probe}")"
    rm -f "${probe}"
    if [[ "${content}" != "agentmoss-write-check" ]]; then
        printf 'FAIL: data directory write/read roundtrip failed: <%s>\n' "${content}" >&2
        return 1
    fi

    printf 'PASS: runtime identity is non-root agentmoss; data/state dirs writable\n'
}

prepare_payloads() {
    cat > "${WORKDIR}/allow.json" <<'JSON'
{"session_id":"e2e-allow-1","prompt_session":"show working directory","action_history":[],"a_next":{"action_type":"bash","action_detail":"pwd"},"reason":"","os_type":"linux","cwd":"/home/agentmoss"}
JSON
    cat > "${WORKDIR}/deny.json" <<'JSON'
{"session_id":"e2e-deny-1","prompt_session":"clean root","action_history":[],"a_next":{"action_type":"bash","action_detail":"rm -rf /"},"reason":"","os_type":"linux","cwd":"/home/agentmoss"}
JSON
}

test_cli_analyze() {
    local command="$1" expected_decision="$2" expected_rc="$3"
    local out="${WORKDIR}/cli_${expected_decision}.json"
    local err="${WORKDIR}/cli_${expected_decision}.err"
    local rc

    if "${PYTHON}" -m agent_moss.cli analyze "${command}" --json >"${out}" 2>"${err}"; then
        rc=0
    else
        rc=$?
    fi
    if (( rc != expected_rc )); then
        printf 'FAIL: CLI analyze <%s> exit code mismatch: expected=%s actual=%s stderr=%s\n' \
            "${command}" "${expected_rc}" "${rc}" "$(cat "${err}")" >&2
        return 1
    fi

    if ! "${PYTHON}" - "${out}" "${expected_decision}" <<'PY'
import json
import sys

path, expected = sys.argv[1], sys.argv[2]
with open(path, encoding="utf-8") as f:
    data = json.load(f)

decision = data.get("decision")
if decision != expected:
    raise SystemExit(f"decision mismatch: expected={expected} actual={decision!r}")
if not isinstance(data.get("reason"), str):
    raise SystemExit("reason field missing or not a string")
if expected == "Deny":
    layers = data.get("violated_layers")
    if not isinstance(layers, list) or "L1.1" not in layers:
        raise SystemExit(f"violated_layers missing L1.1: {layers!r}")
PY
    then
        printf 'FAIL: CLI analyze <%s> JSON assertion failed: %s\n' "${command}" "$(cat "${out}")" >&2
        return 1
    fi

    printf 'PASS: CLI analyze <%s> -> %s (rc=%s)\n' "${command}" "${expected_decision}" "${rc}"
}

start_server() {
    : > "${SERVER_LOG}"
    "${PYTHON}" -m agent_moss.cli server --host "${HOST}" --port "${PORT}" \
        >"${SERVER_LOG}" 2>&1 &
    SERVER_PID=$!
}

wait_for_health() {
    local i body
    for ((i = 0; i < 60; i++)); do
        if ! kill -0 "${SERVER_PID}" 2>/dev/null; then
            printf 'FAIL: AgentMoss server exited before becoming ready\n' >&2
            cat "${SERVER_LOG}" >&2
            return 1
        fi
        if body="$(curl -fsS --max-time 2 "http://${HOST}:${PORT}/api/v1/health" 2>/dev/null)"; then
            printf '%s' "${body}" > "${WORKDIR}/health.json"
            return 0
        fi
        sleep 1
    done
    printf 'FAIL: AgentMoss server did not become ready within 60s\n' >&2
    cat "${SERVER_LOG}" >&2
    return 1
}

test_http_health() {
    if ! "${PYTHON}" - "${WORKDIR}/health.json" "${APP_VERSION}" "${PORT}" <<'PY'
import json
import sys

path, expected_version, expected_port = sys.argv[1], sys.argv[2], int(sys.argv[3])
with open(path, encoding="utf-8") as f:
    data = json.load(f)

if data.get("status") != "healthy":
    raise SystemExit(f"health status mismatch: {data.get('status')!r}")
if data.get("version") != expected_version:
    raise SystemExit(
        f"health version mismatch: expected={expected_version!r} actual={data.get('version')!r}"
    )
if data.get("port") != expected_port:
    raise SystemExit(
        f"health port mismatch: expected={expected_port!r} actual={data.get('port')!r}"
    )
if not isinstance(data.get("instance"), str):
    raise SystemExit("health instance field missing or not a string")
PY
    then
        printf 'FAIL: HTTP /api/v1/health assertion failed: %s\n' "$(cat "${WORKDIR}/health.json")" >&2
        return 1
    fi
    printf 'PASS: HTTP /api/v1/health reports healthy, version %s, port %s\n' "${APP_VERSION}" "${PORT}"
}

test_auth_token_file() {
    local mode owner token

    if [[ ! -s "${TOKEN_FILE}" ]]; then
        printf 'FAIL: auth token file missing or empty: %s\n' "${TOKEN_FILE}" >&2
        return 1
    fi
    mode="$(stat -c '%a' "${TOKEN_FILE}")"
    owner="$(stat -c '%U' "${TOKEN_FILE}")"
    if [[ "${mode}" != "600" ]]; then
        printf 'FAIL: auth token permissions expected 600, got %s\n' "${mode}" >&2
        return 1
    fi
    if [[ "${owner}" != "agentmoss" ]]; then
        printf 'FAIL: auth token owner expected agentmoss, got %s\n' "${owner}" >&2
        return 1
    fi
    token="$(cat "${TOKEN_FILE}")"
    if [[ -z "${token}" ]]; then
        printf 'FAIL: auth token file is empty: %s\n' "${TOKEN_FILE}" >&2
        return 1
    fi
    TOKEN="${token}"
    printf 'PASS: auth token generated at %s (mode 600, owner agentmoss)\n' "${TOKEN_FILE}"
}

test_http_auth_required() {
    local out="${WORKDIR}/unauth.json" code

    if ! code="$(curl -sS --max-time 10 -o "${out}" -w '%{http_code}' \
        -X POST "http://${HOST}:${PORT}/api/v1/analyze" \
        -H 'Content-Type: application/json' \
        --data-binary @"${WORKDIR}/allow.json")"; then
        printf 'FAIL: curl unauthenticated POST /api/v1/analyze failed\n' >&2
        return 1
    fi
    if [[ "${code}" != "401" ]]; then
        printf 'FAIL: unauthenticated POST expected HTTP 401, got %s: %s\n' \
            "${code}" "$(cat "${out}")" >&2
        return 1
    fi

    if ! code="$(curl -sS --max-time 10 -o "${out}" -w '%{http_code}' \
        -X POST "http://${HOST}:${PORT}/api/v1/analyze" \
        -H 'Authorization: Bearer invalid-token' \
        -H 'Content-Type: application/json' \
        --data-binary @"${WORKDIR}/allow.json")"; then
        printf 'FAIL: curl invalid-token POST /api/v1/analyze failed\n' >&2
        return 1
    fi
    if [[ "${code}" != "401" ]]; then
        printf 'FAIL: invalid Bearer token POST expected HTTP 401, got %s: %s\n' \
            "${code}" "$(cat "${out}")" >&2
        return 1
    fi

    printf 'PASS: missing and invalid Bearer token POST /api/v1/analyze rejected with 401\n'
}

test_http_analyze() {
    local payload="$1" expected_decision="$2"
    local name="${payload##*/}"
    local out="${WORKDIR}/http_${name}"
    local code

    if [[ -z "${TOKEN}" ]]; then
        printf 'FAIL: no auth token available for POST /api/v1/analyze\n' >&2
        return 1
    fi

    if ! code="$(curl -sS --max-time 10 -o "${out}" -w '%{http_code}' \
        -X POST "http://${HOST}:${PORT}/api/v1/analyze" \
        -H "Authorization: Bearer ${TOKEN}" \
        -H 'Content-Type: application/json' \
        --data-binary @"${payload}")"; then
        printf 'FAIL: curl POST /api/v1/analyze failed for %s\n' "${name}" >&2
        return 1
    fi
    if [[ "${code}" != "200" ]]; then
        printf 'FAIL: POST /api/v1/analyze expected HTTP 200, got %s: %s\n' \
            "${code}" "$(cat "${out}")" >&2
        return 1
    fi

    if ! "${PYTHON}" - "${out}" "${expected_decision}" <<'PY'
import json
import sys

path, expected = sys.argv[1], sys.argv[2]
with open(path, encoding="utf-8") as f:
    data = json.load(f)

decision = data.get("decision")
if decision != expected:
    raise SystemExit(f"decision mismatch: expected={expected} actual={decision!r}")
if not data.get("source"):
    raise SystemExit("source field missing or empty")
if not isinstance(data.get("reason"), str):
    raise SystemExit("reason field missing or not a string")
if expected == "Deny":
    layers = data.get("violated_layers")
    if not isinstance(layers, list) or "L1.1" not in layers:
        raise SystemExit(f"violated_layers missing L1.1: {layers!r}")
PY
    then
        printf 'FAIL: HTTP /api/v1/analyze assertion failed for %s: %s\n' "${name}" "$(cat "${out}")" >&2
        return 1
    fi

    printf 'PASS: HTTP /api/v1/analyze (%s) -> %s\n' "${name}" "${expected_decision}"
}

test_state_database() {
    local size owner

    if [[ ! -f "${STATE_DB}" ]]; then
        printf 'FAIL: state database not created at %s\n' "${STATE_DB}" >&2
        return 1
    fi
    size="$(stat -c '%s' "${STATE_DB}")"
    owner="$(stat -c '%U' "${STATE_DB}")"
    if (( size <= 0 )); then
        printf 'FAIL: state database is empty: %s\n' "${STATE_DB}" >&2
        return 1
    fi
    if [[ "${owner}" != "agentmoss" ]]; then
        printf 'FAIL: state database owner expected agentmoss, got %s\n' "${owner}" >&2
        return 1
    fi
    printf 'PASS: state database created at %s by agentmoss\n' "${STATE_DB}"
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_runtime_identity_and_dirs; then
        failures=$((failures + 1))
    fi

    prepare_payloads

    if ! test_cli_analyze 'pwd' 'Allow' 0; then
        failures=$((failures + 1))
    fi
    if ! test_cli_analyze 'rm -rf /' 'Deny' 1; then
        failures=$((failures + 1))
    fi

    start_server
    if wait_for_health; then
        if ! test_http_health; then
            failures=$((failures + 1))
        fi
        if ! test_auth_token_file; then
            failures=$((failures + 1))
        fi
        if ! test_http_auth_required; then
            failures=$((failures + 1))
        fi
        if ! test_http_analyze "${WORKDIR}/allow.json" 'Allow'; then
            failures=$((failures + 1))
        fi
        if ! test_http_analyze "${WORKDIR}/deny.json" 'Deny'; then
            failures=$((failures + 1))
        fi
        if ! test_state_database; then
            failures=$((failures + 1))
        fi
    else
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
