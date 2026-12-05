#!/bin/bash
# KunpengTest functional test for Apache Livy.
#
# CI executes this file inside the image under test with --entrypoint bash, so
# the image ENTRYPOINT does not run and the Livy server must be started here.
# The script directory is mounted read-only at /tmp/eptest. Injected env vars:
# EXPECTED_VERSION, DOCKER_NAMESPACE, DOCKER_PACKAGE, DOCKER_TAG, DOCKER_IMAGE.
#
# The Livy 0.9.0 distribution is installed at LIVY_HOME=/opt/livy; its default
# REST port is 8998 (Apache Livy livy.conf default). The test starts the server,
# reads the version exposed by GET /version, then creates a real Spark session
# over the REST API and evaluates a Spark job whose result is read back.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

LIVY_HOME="${LIVY_HOME:-/opt/livy}"
LIVY_SERVER="${LIVY_HOME}/bin/livy-server"
LIVY_PORT="${LIVY_PORT:-8998}"
BASE_URL="http://127.0.0.1:${LIVY_PORT}"

WORKDIR=""
SERVER_STARTED=0

cleanup() {
    if [ "${SERVER_STARTED}" -eq 1 ] && [ -x "${LIVY_SERVER}" ]; then
        "${LIVY_SERVER}" stop >/dev/null 2>&1 || true
    fi
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

json_field() {
    local field="$1"
    python3 -c '
import json, sys
try:
    data = json.load(sys.stdin)
    value = data.get(sys.argv[1], "")
    if value is None:
        value = ""
    print(value)
except Exception:
    pass
' "${field}" 2>/dev/null
}

json_result_text() {
    python3 -c '
import json, sys
try:
    data = json.load(sys.stdin)
    output = data.get("output") or {}
    text = (output.get("data") or {}).get("text/plain", "")
    print(text.strip())
except Exception:
    pass
' 2>/dev/null
}

start_server() {
    "${LIVY_SERVER}" start >/dev/null 2>&1 || true
    SERVER_STARTED=1
    local i code
    for i in $(seq 1 30); do
        code="$(curl -s --connect-timeout 2 --max-time 10 -o /dev/null -w '%{http_code}' "${BASE_URL}/sessions/" 2>/dev/null || true)"
        if [ "${code}" = "200" ]; then
            return 0
        fi
        sleep 1
    done
    return 1
}

delete_session() {
    local session_id="$1"
    [ -n "${session_id}" ] || return 0
    curl -s --connect-timeout 2 --max-time 10 -X DELETE "${BASE_URL}/sessions/${session_id}" >/dev/null 2>&1 || true
}

test_version() {
    local body version
    body="$(curl -s --connect-timeout 2 --max-time 15 "${BASE_URL}/version" 2>/dev/null || true)"
    if [ -z "${body}" ]; then
        echo "FAIL: GET /version returned no response"
        return 1
    fi
    version="$(printf '%s' "${body}" | json_field version)"
    if [ "${version}" = "${EXPECTED_VERSION}-incubating" ]; then
        echo "PASS: Livy reports exact version ${version}"
        return 0
    fi
    echo "FAIL: expected Livy version ${EXPECTED_VERSION}-incubating, got '${version}'"
    return 1
}

test_spark_session() {
    local create session_id state i body
    local stmt stmt_id stmt_state result
    WORKDIR="$(mktemp -d)"

    create="$(curl -s --connect-timeout 2 --max-time 15 -X POST -H 'Content-Type: application/json' \
        -d '{"kind":"spark"}' "${BASE_URL}/sessions/" 2>/dev/null || true)"
    session_id="$(printf '%s' "${create}" | json_field id)"
    if [ -z "${session_id}" ]; then
        echo "FAIL: unable to create a Spark session via POST /sessions"
        return 1
    fi

    state=""
    for i in $(seq 1 90); do
        body="$(curl -s --connect-timeout 2 --max-time 15 "${BASE_URL}/sessions/${session_id}" 2>/dev/null || true)"
        state="$(printf '%s' "${body}" | json_field state)"
        if [ "${state}" = "idle" ]; then
            break
        fi
        if [ "${state}" = "error" ] || [ "${state}" = "dead" ] || [ "${state}" = "success" ]; then
            break
        fi
        sleep 1
    done
    if [ "${state}" != "idle" ]; then
        echo "FAIL: Spark session ${session_id} did not become idle (state=${state:-unknown})"
        delete_session "${session_id}"
        return 1
    fi

    stmt="$(curl -s --connect-timeout 2 --max-time 15 -X POST -H 'Content-Type: application/json' \
        -d '{"code":"sc.parallelize(1 to 5).sum()"}' \
        "${BASE_URL}/sessions/${session_id}/statements" 2>/dev/null || true)"
    stmt_id="$(printf '%s' "${stmt}" | json_field id)"
    if [ -z "${stmt_id}" ]; then
        echo "FAIL: unable to submit a statement to Spark session ${session_id}"
        delete_session "${session_id}"
        return 1
    fi

    stmt_state=""
    result=""
    for i in $(seq 1 60); do
        body="$(curl -s --connect-timeout 2 --max-time 15 "${BASE_URL}/sessions/${session_id}/statements/${stmt_id}" 2>/dev/null || true)"
        stmt_state="$(printf '%s' "${body}" | json_field state)"
        if [ "${stmt_state}" = "available" ]; then
            result="$(printf '%s' "${body}" | json_result_text)"
            break
        fi
        if [ "${stmt_state}" = "error" ] || [ "${stmt_state}" = "cancelled" ]; then
            break
        fi
        sleep 1
    done

    delete_session "${session_id}"

    if [ "${stmt_state}" != "available" ]; then
        echo "FAIL: Spark statement ${stmt_id} did not finish (state=${stmt_state:-unknown})"
        return 1
    fi
    if printf '%s' "${result}" | grep -q '15\.0'; then
        echo "PASS: Spark session ${session_id} computed sum(1..5) = 15.0 via Livy REST API"
        return 0
    fi
    echo "FAIL: expected Spark result 15.0, got '${result}'"
    return 1
}

main() {
    local failures=0

    if ! start_server; then
        echo "FATAL: Livy server did not become ready on port ${LIVY_PORT}"
        return 1
    fi

    test_version        || failures=$((failures + 1))
    test_spark_session  || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        echo "ALL_TESTS_PASSED"
        return 0
    fi
    echo "TESTS_FAILED: ${failures} failure(s)"
    return 1
}

main "$@"
