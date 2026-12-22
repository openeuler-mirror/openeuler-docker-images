#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="cube-api"
APP_HOST="127.0.0.1"
APP_PORT="3000"
LOG_DIR="${LOG_DIR:-/var/log/cube-api}"
WORK_DIR=""
SERVER_PID=""
PROBE_PATH=""

cleanup() {
    if [[ -n "${SERVER_PID}" ]] && kill -0 "${SERVER_PID}" 2>/dev/null; then
        kill "${SERVER_PID}" 2>/dev/null
        wait "${SERVER_PID}" 2>/dev/null
    fi
    if [[ -n "${PROBE_PATH}" && -e "${PROBE_PATH}" ]]; then
        rm -f "${PROBE_PATH}" 2>/dev/null
    fi
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local output rc reported_version

    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${BINARY}" >&2
        return 1
    fi

    if output="$("${BINARY}" --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: cube-api --version exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "cube-api ${EXPECTED_VERSION} "* ]]; then
        printf 'FAIL: version mismatch: expected=<cube-api %s ...> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    reported_version="${output#cube-api }"
    reported_version="${reported_version%% *}"
    if [[ "${reported_version}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: parsed version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${reported_version}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${reported_version}"
}

test_identity_and_log_dir() {
    local current_user uid readback

    current_user="$(id -un)"
    if [[ "${current_user}" != "cube" ]]; then
        printf 'FAIL: expected runtime user cube, got <%s>\n' "${current_user}" >&2
        return 1
    fi

    uid="$(id -u)"
    if [[ "${uid}" == "0" ]]; then
        printf 'FAIL: expected non-root runtime user, got uid 0\n' >&2
        return 1
    fi

    if [[ ! -d "${LOG_DIR}" ]]; then
        printf 'FAIL: log directory does not exist: %s\n' "${LOG_DIR}" >&2
        return 1
    fi

    PROBE_PATH="${LOG_DIR}/.cube-api-write-probe-$$"
    if ! printf 'cube-api-probe' > "${PROBE_PATH}"; then
        printf 'FAIL: cannot write to %s as %s\n' "${LOG_DIR}" "${current_user}" >&2
        return 1
    fi
    if ! readback="$(<"${PROBE_PATH}")"; then
        printf 'FAIL: cannot read back %s\n' "${PROBE_PATH}" >&2
        return 1
    fi
    if [[ "${readback}" != "cube-api-probe" ]]; then
        printf 'FAIL: log directory write/read mismatch: <%s>\n' "${readback}" >&2
        return 1
    fi
    if ! rm -f "${PROBE_PATH}"; then
        printf 'FAIL: cannot remove probe file %s\n' "${PROBE_PATH}" >&2
        return 1
    fi
    PROBE_PATH=""

    printf 'PASS: runtime identity cube (non-root) and writable LOG_DIR %s\n' "${LOG_DIR}"
}

test_openapi_export() {
    local spec output rc expected_output

    spec="${WORK_DIR}/openapi.yml"
    if output="$("${BINARY}" --export-openapi "${spec}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: cube-api --export-openapi exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    expected_output="exported OpenAPI to ${spec}"
    if [[ "${output}" != "${expected_output}" ]]; then
        printf 'FAIL: export output mismatch: expected=<%s> actual=<%s>\n' \
            "${expected_output}" "${output}" >&2
        return 1
    fi

    if [[ ! -s "${spec}" ]]; then
        printf 'FAIL: OpenAPI export file is missing or empty: %s\n' "${spec}" >&2
        return 1
    fi

    printf 'PASS: OpenAPI spec exported to %s\n' "${spec}"
}

test_service_http_and_logs() {
    local health="" rc code resp_file resp_body log_found="" f i

    "${BINARY}" --bind "${APP_HOST}:${APP_PORT}" --debug \
        > "${WORK_DIR}/cube-api-server.log" 2>&1 &
    SERVER_PID=$!

    for ((i = 0; i < 30; i++)); do
        if health="$(curl -fsS --max-time 2 \
            "http://${APP_HOST}:${APP_PORT}/health" 2>/dev/null)"; then
            break
        fi
        health=""
        if ! kill -0 "${SERVER_PID}" 2>/dev/null; then
            printf 'FAIL: cube-api exited before becoming ready\n' >&2
            tail -n 100 "${WORK_DIR}/cube-api-server.log" >&2
            return 1
        fi
        sleep 1
    done

    if [[ -z "${health}" ]]; then
        printf 'FAIL: cube-api did not become ready on %s:%s\n' \
            "${APP_HOST}" "${APP_PORT}" >&2
        tail -n 100 "${WORK_DIR}/cube-api-server.log" >&2
        return 1
    fi

    if [[ "${health}" != '{"status":"ok"}' ]]; then
        printf 'FAIL: /health response mismatch: expected=<{"status":"ok"}> actual=<%s>\n' \
            "${health}" >&2
        return 1
    fi

    resp_file="${WORK_DIR}/create-v2-response.json"
    if code="$(curl -sS --max-time 5 -o "${resp_file}" -w '%{http_code}' \
        -X POST -H 'Content-Type: application/json' \
        -d '{"templateID":"tpl-1","autoPauseMemory":false}' \
        "http://${APP_HOST}:${APP_PORT}/v2/sandboxes")"; then
        :
    else
        rc=$?
        printf 'FAIL: POST /v2/sandboxes request failed with rc %s\n' "${rc}" >&2
        return 1
    fi
    if [[ "${code}" != "400" ]]; then
        printf 'FAIL: POST /v2/sandboxes expected HTTP 400, got %s: %s\n' \
            "${code}" "$(<"${resp_file}")" >&2
        return 1
    fi
    resp_body="$(<"${resp_file}")"
    if [[ "${resp_body}" != *'"code":400'* ]]; then
        printf 'FAIL: POST /v2/sandboxes error code mismatch: %s\n' "${resp_body}" >&2
        return 1
    fi
    if [[ "${resp_body}" != *'autoPauseMemory=false is not accepted'* ]]; then
        printf 'FAIL: POST /v2/sandboxes error message mismatch: %s\n' "${resp_body}" >&2
        return 1
    fi

    resp_file="${WORK_DIR}/list-v2-response.json"
    if code="$(curl -sS --max-time 5 -o "${resp_file}" -w '%{http_code}' \
        "http://${APP_HOST}:${APP_PORT}/v2/sandboxes?limit=0")"; then
        :
    else
        rc=$?
        printf 'FAIL: GET /v2/sandboxes?limit=0 request failed with rc %s\n' "${rc}" >&2
        return 1
    fi
    if [[ "${code}" != "400" ]]; then
        printf 'FAIL: GET /v2/sandboxes?limit=0 expected HTTP 400, got %s: %s\n' \
            "${code}" "$(<"${resp_file}")" >&2
        return 1
    fi
    resp_body="$(<"${resp_file}")"
    if [[ "${resp_body}" != *'"code":400'* ]]; then
        printf 'FAIL: GET /v2/sandboxes?limit=0 error code mismatch: %s\n' "${resp_body}" >&2
        return 1
    fi
    if [[ "${resp_body}" != *'limit must be between 1 and 1000'* ]]; then
        printf 'FAIL: GET /v2/sandboxes?limit=0 error message mismatch: %s\n' "${resp_body}" >&2
        return 1
    fi

    for ((i = 0; i < 20; i++)); do
        for f in "${LOG_DIR}"/*; do
            if [[ -f "${f}" ]] && grep -q '"event":"api.request"' "${f}" 2>/dev/null; then
                log_found="${f}"
                break
            fi
        done
        if [[ -n "${log_found}" ]]; then
            break
        fi
        sleep 1
    done
    if [[ -z "${log_found}" ]]; then
        printf 'FAIL: no api.request event persisted under LOG_DIR=%s\n' "${LOG_DIR}" >&2
        ls -la "${LOG_DIR}" >&2
        return 1
    fi

    printf 'PASS: cube-api HTTP health, request validation, and log persistence\n'
}

main() {
    local failures=0

    if ! WORK_DIR="$(mktemp -d)"; then
        printf 'FAIL: cannot create temporary work directory\n' >&2
        return 1
    fi

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_identity_and_log_dir; then
        failures=$((failures + 1))
    fi
    if ! test_openapi_export; then
        failures=$((failures + 1))
    fi
    if ! test_service_http_and_logs; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
