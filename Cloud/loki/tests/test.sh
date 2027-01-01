#!/bin/bash
# KunpengTest functional test for loki.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

APP_NAME="loki"
CONFIG_FILE="/etc/loki/local-config.yaml"
BASE_URL="http://127.0.0.1:3100"
LOKI_PID=""
WORKDIR=""

cleanup() {
    if [ -n "${LOKI_PID}" ]; then
        kill "${LOKI_PID}" 2>/dev/null
        wait "${LOKI_PID}" 2>/dev/null
    fi
    if [ -n "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}

trap cleanup EXIT

version_matches() {
    local token="$1" part
    token="${token#v}"
    token="${token#V}"
    [ "${token}" = "${EXPECTED_VERSION}" ] && return 0
    while IFS= read -r part; do
        [ -n "${part}" ] || continue
        part="${part#v}"
        part="${part#V}"
        [ "${part}" = "${EXPECTED_VERSION}" ] && return 0
    done < <(printf '%s\n' "${token}" | tr '/-' '\n')
    if [[ "${token}" =~ ^([0-9]+(\.[0-9A-Za-z]+)+) ]] && [ "${BASH_REMATCH[1]}" = "${EXPECTED_VERSION}" ]; then
        return 0
    fi
    return 1
}

test_version() {
    local out token
    out="$(loki --version 2>&1 || true)"
    if [ -z "${out}" ]; then
        printf 'FAIL: %s produced no version output\n' "${APP_NAME}"
        return 1
    fi
    for token in $(printf '%s\n' "${out}" | tr -c 'A-Za-z0-9._+-' ' '); do
        if version_matches "${token}"; then
            printf 'PASS: %s reports version %s\n' "${APP_NAME}" "${EXPECTED_VERSION}"
            return 0
        fi
    done
    printf 'FAIL: expected %s version %s, got: %s\n' "${APP_NAME}" "${EXPECTED_VERSION}" \
        "$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-300)"
    return 1
}

start_loki() {
    loki -config.file="${CONFIG_FILE}" >"${WORKDIR}/loki.log" 2>&1 &
    LOKI_PID=$!
    local i
    for i in $(seq 1 120); do
        if curl -fsS "${BASE_URL}/ready" >/dev/null 2>&1; then
            return 0
        fi
        if ! kill -0 "${LOKI_PID}" 2>/dev/null; then
            return 1
        fi
        sleep 1
    done
    return 1
}

test_service_ready() {
    if curl -fsS "${BASE_URL}/ready" >/dev/null 2>&1; then
        printf 'PASS: %s readiness endpoint reports ready\n' "${APP_NAME}"
        return 0
    fi
    printf 'FAIL: %s readiness endpoint is not ready\n' "${APP_NAME}"
    return 1
}

test_push_query() {
    local ts line response
    ts="$(date +%s%N)"
    line="loki-functional-test-${ts}"
    if ! printf '{"streams":[{"stream":{"job":"loki-test"},"values":[["%s","%s"]]}]}' "${ts}" "${line}" | \
        curl -fsS -o /dev/null -H "Content-Type: application/json" -X POST "${BASE_URL}/loki/api/v1/push" --data-binary @-; then
        printf 'FAIL: %s rejected log push request\n' "${APP_NAME}"
        return 1
    fi
    response="$(curl -fsS -G "${BASE_URL}/loki/api/v1/query_range" \
        --data-urlencode 'query={job="loki-test"}' \
        --data-urlencode "start=${ts}" \
        --data-urlencode "end=$((ts + 60000000000))" \
        --data-urlencode "limit=10" 2>&1 || true)"
    if printf '%s' "${response}" | grep -q "${line}"; then
        printf 'PASS: %s stored and returned pushed log entry\n' "${APP_NAME}"
        return 0
    fi
    printf 'FAIL: %s query did not return pushed log entry\n' "${APP_NAME}"
    return 1
}

main() {
    local failures=0
    WORKDIR="$(mktemp -d)"
    test_version || failures=$((failures + 1))
    if start_loki; then
        test_service_ready || failures=$((failures + 1))
        test_push_query || failures=$((failures + 1))
    else
        printf 'FAIL: %s failed to start or become ready\n' "${APP_NAME}"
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
