#!/bin/bash
# KunpengTest: version-evidence=upstream
#
# Functional test for the TencentDB Agent Memory (MemoryCore Gateway) image.
#
# The image is built from the upstream tag v${VERSION} (Dockerfile), but the
# MemoryCore runtime does not expose a version command or endpoint reporting
# that repository release tag: /health reports the gateway schema version
# (0.1.0) and /app/package.json reports the npm package version
# (1.0.2-beta.1), neither of which equals the image version. The pipeline
# verifies the release tag against upstream; inside the image this test
# requires EXPECTED_VERSION and verifies real service behaviour:
#   1. GET /health is reachable and reports a ready vector store.
#   2. POST /v2/conversation/add writes an L0 conversation message.
#   3. POST /v2/conversation/query reads the exact message back.
#   4. The standalone gateway persists the message under ${TDAI_DATA_DIR}.


: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

APP_NAME="tencentdb-agent-memory"
BASE_URL="${TDAI_TEST_BASE_URL:-http://127.0.0.1:8420}"
DATA_DIR="${TDAI_DATA_DIR:-/data/tdai-memory}"
WORKDIR=""
TEST_SESSION_ID=""
TEST_MARKER=""
SERVER_PID=""
SERVER_LOG="/tmp/${APP_NAME}-gateway-test.log"

cleanup() {
    stop_service
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

fail() {
    printf 'FAIL: %s\n' "$*" >&2
    return 1
}

require_tools() {
    local tool
    for tool in curl node; do
        if ! command -v "${tool}" >/dev/null 2>&1; then
            fail "required runtime tool not found in image: ${tool}"
            return 1
        fi
    done
    printf 'PASS: runtime tools available (curl, node)\n'
}

http_request() {
    local method="$1" path="$2" out_file="$3"
    shift 3
    local status rc

    if status="$(curl --silent --show-error --max-time 15 \
        --request "${method}" \
        --header 'Authorization: Bearer tdai-test-token' \
        --header 'x-tdai-service-id: default' \
        --header 'Content-Type: application/json' \
        --output "${out_file}" \
        --write-out '%{http_code}' \
        "$@" \
        "${BASE_URL}${path}")"; then
        :
    else
        rc=$?
        fail "curl ${method} ${path} exited ${rc}"
        return 1
    fi
    printf '%s\n' "${status}"
}

test_health() {
    local health_file="${WORKDIR}/health.json"
    local status rc out

    if ! status="$(http_request GET /health "${health_file}")"; then
        return 1
    fi
    if [[ "${status}" != "200" ]]; then
        fail "GET /health returned HTTP ${status}: $(tr '\n' ' ' < "${health_file}" | cut -c1-300)"
        return 1
    fi

    if out="$(node -e '
const fs = require("node:fs");
const body = JSON.parse(fs.readFileSync(process.argv[1], "utf8"));
if (body.status !== "ok") {
  throw new Error("unexpected health status: " + JSON.stringify(body.status));
}
if (!body.stores || body.stores.vectorStore !== true) {
  throw new Error("vector store is not ready: " + JSON.stringify(body.stores));
}
console.log("PASS: health reports status=ok version=" + body.version +
  " vectorStore=" + body.stores.vectorStore +
  " ftsAvailable=" + body.stores.ftsAvailable);
' "${health_file}" 2>&1)"; then
        printf '%s\n' "${out}"
    else
        rc=$?
        fail "GET /health payload check failed (rc=${rc}): ${out}"
        return 1
    fi
}

test_conversation_roundtrip() {
    local add_req="${WORKDIR}/add_request.json"
    local add_res="${WORKDIR}/add_response.json"
    local query_req="${WORKDIR}/query_request.json"
    local query_res="${WORKDIR}/query_response.json"
    local status rc out

    TEST_SESSION_ID="tdai-test-${RANDOM}-$$"
    TEST_MARKER="tdai-e2e-marker-${TEST_SESSION_ID}"

    printf '{"session_id":"%s","messages":[{"role":"user","content":"%s"}]}\n' \
        "${TEST_SESSION_ID}" "${TEST_MARKER}" > "${add_req}"

    if ! status="$(http_request POST /v2/conversation/add "${add_res}" --data-binary "@${add_req}")"; then
        return 1
    fi
    if [[ "${status}" != "200" ]]; then
        fail "POST /v2/conversation/add returned HTTP ${status}: $(tr '\n' ' ' < "${add_res}" | cut -c1-300)"
        return 1
    fi

    if out="$(node -e '
const fs = require("node:fs");
const body = JSON.parse(fs.readFileSync(process.argv[1], "utf8"));
if (body.code !== 0) {
  throw new Error("add envelope code=" + body.code + " message=" + body.message);
}
const data = body.data || {};
if (data.total_count !== 1) {
  throw new Error("unexpected total_count: " + JSON.stringify(data.total_count));
}
if (!Array.isArray(data.accepted_ids) || data.accepted_ids.length !== 1) {
  throw new Error("unexpected accepted_ids: " + JSON.stringify(data.accepted_ids));
}
if (!Array.isArray(data.accepted_versions) || data.accepted_versions[0] !== "v1") {
  throw new Error("unexpected accepted_versions: " + JSON.stringify(data.accepted_versions));
}
console.log("PASS: conversation add accepted id=" + data.accepted_ids[0]);
' "${add_res}" 2>&1)"; then
        printf '%s\n' "${out}"
    else
        rc=$?
        fail "conversation add payload check failed (rc=${rc}): ${out}"
        return 1
    fi

    printf '{"session_id":"%s","limit":20,"offset":0}\n' "${TEST_SESSION_ID}" > "${query_req}"

    if ! status="$(http_request POST /v2/conversation/query "${query_res}" --data-binary "@${query_req}")"; then
        return 1
    fi
    if [[ "${status}" != "200" ]]; then
        fail "POST /v2/conversation/query returned HTTP ${status}: $(tr '\n' ' ' < "${query_res}" | cut -c1-300)"
        return 1
    fi

    if out="$(node -e '
const fs = require("node:fs");
const body = JSON.parse(fs.readFileSync(process.argv[1], "utf8"));
const expectedSession = process.argv[2];
const expectedMarker = process.argv[3];
if (body.code !== 0) {
  throw new Error("query envelope code=" + body.code + " message=" + body.message);
}
const data = body.data || {};
const messages = Array.isArray(data.messages) ? data.messages : [];
if (!messages.some((m) =>
  m.content === expectedMarker &&
  m.role === "user" &&
  m.session_id === expectedSession
)) {
  throw new Error("expected message not found in query response: " + JSON.stringify(messages));
}
if (typeof data.total !== "number" || data.total < 1) {
  throw new Error("unexpected query total: " + JSON.stringify(data.total));
}
console.log("PASS: conversation query returned session=" + expectedSession +
  " total=" + data.total + " content=" + expectedMarker);
' "${query_res}" "${TEST_SESSION_ID}" "${TEST_MARKER}" 2>&1)"; then
        printf '%s\n' "${out}"
    else
        rc=$?
        fail "conversation query payload check failed (rc=${rc}): ${out}"
        return 1
    fi
}

test_data_persistence() {
    local conv_dir="${DATA_DIR}/conversations"

    if [[ -z "${TEST_MARKER}" ]]; then
        fail "no conversation marker available for persistence check"
        return 1
    fi
    if [[ ! -d "${conv_dir}" ]]; then
        fail "conversation directory missing: ${conv_dir}"
        return 1
    fi
    if [[ ! -w "${DATA_DIR}" ]]; then
        fail "data directory is not writable: ${DATA_DIR}"
        return 1
    fi
    if ! grep -r -F -q -- "${TEST_MARKER}" "${conv_dir}"; then
        fail "persisted conversation JSONL under ${conv_dir} does not contain marker ${TEST_MARKER}"
        return 1
    fi
    if [[ ! -s "${DATA_DIR}/vectors.db" ]]; then
        fail "SQLite vector store missing or empty: ${DATA_DIR}/vectors.db"
        return 1
    fi
    printf 'PASS: conversation persisted under %s and vector store exists\n' "${conv_dir}"
}

start_service() {
    local attempts=150

    if ! command -v node >/dev/null 2>&1; then
        fail "node runtime not found in image"
        return 1
    fi
    if [[ ! -f /app/src/gateway/server.ts ]]; then
        fail "gateway entrypoint not found: /app/src/gateway/server.ts"
        return 1
    fi

    (cd /app && exec node --import tsx src/gateway/server.ts) \
        >"${SERVER_LOG}" 2>&1 &
    SERVER_PID=$!

    while (( attempts > 0 )); do
        if ! kill -0 "${SERVER_PID}" 2>/dev/null; then
            fail "gateway process exited before becoming ready"
            if [[ -f "${SERVER_LOG}" ]]; then
                cat "${SERVER_LOG}" >&2 || true
            fi
            return 1
        fi
        if curl --silent --show-error --fail --max-time 2 --output /dev/null \
            --header 'Authorization: Bearer tdai-test-token' \
            --header 'x-tdai-service-id: default' \
            "${BASE_URL}/health" 2>/dev/null; then
            printf 'PASS: gateway service is ready on %s\n' "${BASE_URL}"
            return 0
        fi
        sleep 0.2
        attempts=$((attempts - 1))
    done

    fail "gateway service did not become ready on ${BASE_URL}"
    if [[ -f "${SERVER_LOG}" ]]; then
        cat "${SERVER_LOG}" >&2 || true
    fi
    return 1
}

stop_service() {
    if [[ -n "${SERVER_PID}" ]] && kill -0 "${SERVER_PID}" 2>/dev/null; then
        kill "${SERVER_PID}" 2>/dev/null || true
        wait "${SERVER_PID}" 2>/dev/null || true
    fi
    SERVER_PID=""
}

main() {
    local failures=0

    WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/${APP_NAME}-test.XXXXXX")" || {
        printf 'FAIL: cannot create temporary directory\n' >&2
        return 1
    }

    require_tools || failures=$((failures + 1))
    if start_service; then
        test_health || failures=$((failures + 1))
        test_conversation_roundtrip || failures=$((failures + 1))
        test_data_persistence || failures=$((failures + 1))
        stop_service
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
