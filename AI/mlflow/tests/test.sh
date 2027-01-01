#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

APP_NAME="mlflow"
PORT="5000"
BASE_URL="http://127.0.0.1:${PORT}"
TMP_DIR=""
SERVER_PID=""

cleanup() {
    if [ -n "${SERVER_PID}" ] && kill -0 "${SERVER_PID}" 2>/dev/null; then
        kill -TERM "${SERVER_PID}" 2>/dev/null || true
        local i
        for i in $(seq 1 50); do
            if ! kill -0 "${SERVER_PID}" 2>/dev/null; then
                break
            fi
            sleep 0.2
        done
        if kill -0 "${SERVER_PID}" 2>/dev/null; then
            kill -KILL "${SERVER_PID}" 2>/dev/null || true
        fi
        wait "${SERVER_PID}" 2>/dev/null || true
    fi
    if [ -n "${TMP_DIR}" ] && [ -d "${TMP_DIR}" ]; then
        rm -rf "${TMP_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local out
    out="$(python3 -c 'import mlflow; print(mlflow.__version__)' 2>/dev/null || true)"
    if [ "${out}" = "${EXPECTED_VERSION}" ]; then
        printf 'PASS: %s reports version %s\n' "${APP_NAME}" "${out}"
        return 0
    fi
    printf 'FAIL: expected %s version %s, got: %s\n' "${APP_NAME}" "${EXPECTED_VERSION}" "${out}"
    return 1
}

start_server() {
    TMP_DIR="$(mktemp -d /tmp/mlflow-test-XXXXXX)"
    export MLFLOW_TRACKING_URI="/mlflow"
    nohup mlflow server --backend-store-uri /mlflow --default-artifact-root /mlflow --host 0.0.0.0 >"${TMP_DIR}/server.log" 2>&1 &
    SERVER_PID=$!
    local i
    for i in $(seq 1 120); do
        if ! kill -0 "${SERVER_PID}" 2>/dev/null; then
            printf 'FAIL: mlflow server exited before becoming ready\n' >&2
            tail -n 50 "${TMP_DIR}/server.log" >&2 || true
            return 1
        fi
        if curl -fsS --max-time 2 "${BASE_URL}/health" >/dev/null 2>&1; then
            return 0
        fi
        sleep 1
    done
    printf 'FAIL: mlflow server did not become ready within 120s\n' >&2
    tail -n 50 "${TMP_DIR}/server.log" >&2 || true
    return 1
}

test_server_health() {
    local body
    body="$(curl -fsS --max-time 5 "${BASE_URL}/health" 2>/dev/null || true)"
    if [ "${body}" = "OK" ]; then
        printf 'PASS: mlflow health endpoint returns OK\n'
        return 0
    fi
    printf 'FAIL: mlflow health endpoint returned: %s\n' "${body}"
    return 1
}

test_tracking_api() {
    local name response get_response
    name="test-exp-$$"
    response="$(curl -fsS --max-time 10 -X POST "${BASE_URL}/api/2.0/mlflow/experiments/create" -H 'Content-Type: application/json' -d "{\"name\":\"${name}\"}" 2>/dev/null || true)"
    if ! printf '%s' "${response}" | grep -q '"experiment_id"'; then
        printf 'FAIL: mlflow create experiment failed: %s\n' "${response}"
        return 1
    fi
    get_response="$(curl -fsS --max-time 10 "${BASE_URL}/api/2.0/mlflow/experiments/get-by-name?experiment_name=${name}" 2>/dev/null || true)"
    if printf '%s' "${get_response}" | grep -q "\"name\"[[:space:]]*:[[:space:]]*\"${name}\""; then
        printf 'PASS: mlflow tracking API creates and retrieves experiment %s\n' "${name}"
        return 0
    fi
    printf 'FAIL: mlflow get experiment failed: %s\n' "${get_response}"
    return 1
}

main() {
    local failures=0
    test_version || failures=$((failures + 1))
    if start_server; then
        test_server_health || failures=$((failures + 1))
        test_tracking_api || failures=$((failures + 1))
    else
        failures=$((failures + 1))
    fi
    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"
