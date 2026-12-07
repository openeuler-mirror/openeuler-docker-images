#!/bin/bash
# KunpengTest functional test for ClickHouse.
#
# CI runs this file inside the image with --entrypoint bash and mounts the
# script directory read-only at /tmp/eptest, so the image ENTRYPOINT does not
# start the server. This script launches /entrypoint.sh itself, waits for the
# HTTP interface, then exercises the SQL write/read path through the native
# client, and finally cleans everything up.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WORKDIR=""
SERVER_PID=""
SERVER_LOG=""

cleanup() {
    if [ -n "${SERVER_PID}" ] && kill -0 "${SERVER_PID}" 2>/dev/null; then
        kill "${SERVER_PID}" 2>/dev/null || true
        sleep 1
        kill -9 "${SERVER_PID}" 2>/dev/null || true
        wait "${SERVER_PID}" 2>/dev/null || true
    fi
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

start_server() {
    if [ -n "${SERVER_PID}" ] && kill -0 "${SERVER_PID}" 2>/dev/null; then
        return 0
    fi
    if [ -z "${WORKDIR}" ] || [ ! -d "${WORKDIR}" ]; then
        WORKDIR="$(mktemp -d)" || return 1
    fi
    SERVER_LOG="${WORKDIR}/clickhouse-server.log"
    /entrypoint.sh >"${SERVER_LOG}" 2>&1 &
    SERVER_PID=$!
    return 0
}

http_ping() {
    curl -s --max-time 1 http://127.0.0.1:8123/ping 2>/dev/null || true
}

wait_ready() {
    local tries="${1:-30}" i=0
    while [ "${i}" -lt "${tries}" ]; do
        if [ "$(http_ping)" = "Ok." ]; then
            return 0
        fi
        i=$((i + 1))
        sleep 1
    done
    return 1
}

test_version() {
    local out reported=""
    out="$(clickhouse-client --version 2>&1 || true)"
    if [[ "${out}" =~ ClickHouse\ client\ version\ ([^[:space:]]+) ]]; then
        reported="${BASH_REMATCH[1]}"
    fi
    if [ -n "${reported}" ] && [ "${reported}" = "${EXPECTED_VERSION}" ]; then
        echo "PASS: clickhouse-client reports exact version ${reported}"
        return 0
    fi
    echo "FAIL: expected version ${EXPECTED_VERSION}, got '$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-200)'"
    return 1
}

test_service_ready() {
    if ! start_server; then
        echo "FATAL: could not launch /entrypoint.sh"
        return 1
    fi
    if wait_ready 30; then
        echo "PASS: ClickHouse HTTP interface /ping answered Ok."
        return 0
    fi
    echo "FAIL: ClickHouse HTTP interface /ping did not answer within 30s"
    return 1
}

test_sql_roundtrip() {
    local table="eptest_${RANDOM}_$$" create insert count_sum name rc
    if ! start_server; then
        echo "FATAL: could not launch /entrypoint.sh"
        return 1
    fi
    if ! wait_ready 30; then
        echo "FAIL: server not ready for SQL round-trip"
        return 1
    fi

    create="$(clickhouse-client --query "CREATE TABLE ${table} (id UInt32, s String) ENGINE = MergeTree ORDER BY id" 2>&1)"
    rc=$?
    if [ "${rc}" -ne 0 ]; then
        echo "FAIL: CREATE TABLE failed: $(printf '%s' "${create}" | tr '\n' ' ' | cut -c1-200)"
        return 1
    fi

    insert="$(clickhouse-client --query "INSERT INTO ${table} VALUES (1, 'alpha'), (2, 'beta'), (3, 'gamma')" 2>&1)"
    rc=$?
    if [ "${rc}" -ne 0 ]; then
        clickhouse-client --query "DROP TABLE IF EXISTS ${table}" >/dev/null 2>&1 || true
        echo "FAIL: INSERT failed: $(printf '%s' "${insert}" | tr '\n' ' ' | cut -c1-200)"
        return 1
    fi

    count_sum="$(clickhouse-client --query "SELECT count(), sum(id) FROM ${table}" 2>&1)"
    rc=$?
    name="$(clickhouse-client --query "SELECT s FROM ${table} WHERE id = 2" 2>&1)"
    clickhouse-client --query "DROP TABLE IF EXISTS ${table}" >/dev/null 2>&1 || true
    if [ "${rc}" -ne 0 ]; then
        echo "FAIL: SELECT failed: $(printf '%s' "${count_sum}" | tr '\n' ' ' | cut -c1-200)"
        return 1
    fi
    if [ "${count_sum}" != "$(printf '3\t6')" ]; then
        echo "FAIL: expected '3<TAB>6' from count/sum, got '$(printf '%s' "${count_sum}" | tr '\t' ' ' | tr '\n' ' ')'"
        return 1
    fi
    if [ "${name}" != "beta" ]; then
        echo "FAIL: expected 'beta' for id=2, got '$(printf '%s' "${name}" | tr '\n' ' ' | cut -c1-200)'"
        return 1
    fi
    echo "PASS: SQL CREATE/INSERT/SELECT round-trip returned 3 rows with sum 6 and id=2 value beta"
    return 0
}

main() {
    local failures=0
    test_version         || failures=$((failures + 1))
    test_service_ready   || failures=$((failures + 1))
    test_sql_roundtrip   || failures=$((failures + 1))
    if [ "${failures}" -eq 0 ]; then
        echo "ALL_TESTS_PASSED"
        return 0
    fi
    echo "TESTS_FAILED: ${failures} failure(s)"
    return 1
}

main "$@"
