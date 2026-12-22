#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

PGDATA="${PGDATA:-/var/lib/pgsql/data}"
POSTGRES_USER="${POSTGRES_USER:-postgres}"
POSTGRES_DB="${POSTGRES_DB:-graph}"
PGHOST="/var/run/postgresql"
export PGDATA POSTGRES_USER POSTGRES_DB PGHOST

SERVER_PID=""
LOG_FILE=""

cleanup() {
    if [[ -n "${SERVER_PID}" ]] && kill -0 "${SERVER_PID}" 2>/dev/null; then
        kill -TERM "${SERVER_PID}" 2>/dev/null || true
        for _ in $(seq 1 30); do
            kill -0 "${SERVER_PID}" 2>/dev/null || break
            sleep 1
        done
        kill -KILL "${SERVER_PID}" 2>/dev/null || true
        wait "${SERVER_PID}" 2>/dev/null || true
    fi
    if [[ -n "${LOG_FILE}" ]]; then
        rm -f "${LOG_FILE}"
    fi
}
trap cleanup EXIT

run_sql() {
    psql -X -h "${PGHOST}" -U "${POSTGRES_USER}" -d "${POSTGRES_DB}" \
        -v ON_ERROR_STOP=1 "$@"
}

start_postgres() {
    LOG_FILE="$(mktemp)"
    export POSTGRES_PASSWORD="${POSTGRES_PASSWORD:-pggraph_test_password}"
    /usr/local/bin/pggraph-entrypoint.sh postgres \
        -c shared_preload_libraries=pg_cron,graph \
        -c cron.database_name="${POSTGRES_DB}" >"${LOG_FILE}" 2>&1 &
    SERVER_PID=$!

    local attempt first second
    for attempt in $(seq 1 60); do
        if ! kill -0 "${SERVER_PID}" 2>/dev/null; then
            printf 'FAIL: postgres exited during startup\n' >&2
            cat "${LOG_FILE}" >&2
            return 1
        fi
        if first="$(run_sql -tAc "SELECT count(*) FROM pg_extension WHERE extname IN ('graph', 'pg_cron')" 2>/dev/null)" \
            && [[ "${first}" == "2" ]]; then
            sleep 1
            if ! kill -0 "${SERVER_PID}" 2>/dev/null; then
                printf 'FAIL: postgres exited during initialization restart\n' >&2
                cat "${LOG_FILE}" >&2
                return 1
            fi
            if second="$(run_sql -tAc "SELECT count(*) FROM pg_extension WHERE extname IN ('graph', 'pg_cron')" 2>/dev/null)" \
                && [[ "${second}" == "2" ]]; then
                return 0
            fi
        fi
        sleep 1
    done

    printf 'FAIL: postgres did not become ready with graph and pg_cron extensions\n' >&2
    cat "${LOG_FILE}" >&2
    return 1
}

test_identity_and_data_dir() {
    local user probe
    user="$(id -un)"
    if [[ "${user}" != "postgres" ]]; then
        printf 'FAIL: expected runtime user postgres, got <%s>\n' "${user}" >&2
        return 1
    fi
    if [[ ! -d "${PGDATA}" || ! -w "${PGDATA}" ]]; then
        printf 'FAIL: PGDATA is not a writable directory: %s\n' "${PGDATA}" >&2
        return 1
    fi
    if [[ ! -f "${PGDATA}/PG_VERSION" ]]; then
        printf 'FAIL: PGDATA was not initialized: %s/PG_VERSION missing\n' "${PGDATA}" >&2
        return 1
    fi
    probe="${PGDATA}/.pggraph-write-test-$$"
    printf 'pggraph-write-probe\n' > "${probe}"
    if [[ "$(cat "${probe}")" != "pggraph-write-probe" ]]; then
        printf 'FAIL: write/read probe in PGDATA failed\n' >&2
        rm -f "${probe}"
        return 1
    fi
    rm -f "${probe}"
    printf 'PASS: runtime user postgres and writable PGDATA %s\n' "${PGDATA}"
}

test_version() {
    local version_out rc
    if version_out="$(run_sql -tAc "SELECT extversion FROM pg_extension WHERE extname = 'graph'" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: extension version query exited %s: %s\n' "${rc}" "${version_out}" >&2
        return 1
    fi
    if [[ "${version_out}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: graph extension version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${version_out}" >&2
        return 1
    fi
    printf 'PASS: exact graph extension version: %s\n' "${version_out}"
}

test_core_graph_path() {
    local attempt output ok status rc

    if ! run_sql >/dev/null <<'SQL'
SELECT graph.reset(true);
DROP TABLE IF EXISTS people CASCADE;
DROP TABLE IF EXISTS companies CASCADE;
CREATE TABLE companies (
    id text PRIMARY KEY,
    name text NOT NULL
);
CREATE TABLE people (
    id text PRIMARY KEY,
    name text NOT NULL,
    company_id text REFERENCES companies(id)
);
INSERT INTO companies VALUES
    ('c1', 'Acme Bank'),
    ('c2', 'Northwind Trading');
INSERT INTO people VALUES
    ('p1', 'Alice', 'c1'),
    ('p2', 'Bob', 'c1'),
    ('p3', 'Carol', 'c2');
SQL
    then
        printf 'FAIL: failed to create and populate source tables\n' >&2
        return 1
    fi

    ok=0
    output=""
    for attempt in $(seq 1 30); do
        if output="$(run_sql -tAc "SELECT * FROM graph.auto_discover('public')" 2>&1)"; then
            ok=1
            break
        fi
        if [[ "${output}" != *PG006* ]]; then
            printf 'FAIL: graph.auto_discover failed: %s\n' "${output}" >&2
            return 1
        fi
        sleep 1
    done
    if (( ok == 0 )); then
        printf 'FAIL: graph.auto_discover remained locked: %s\n' "${output}" >&2
        return 1
    fi

    if output="$(run_sql -tAc "SELECT count(*) FROM graph.search('name', 'Alice', mode := 'exact'); SELECT node_count || ':' || edge_count FROM graph.status();" 2>&1)"; then
        status="${output##*$'\n'}"
    else
        rc=$?
        printf 'FAIL: graph.status query exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi
    if [[ "${status}" != "5:6" ]]; then
        printf 'FAIL: graph status mismatch: expected=<5:6> actual=<%s>\n' "${status}" >&2
        return 1
    fi

    if output="$(run_sql -tAc "SELECT count(*) FROM graph.search('name', 'Alice', mode := 'exact') WHERE node_id = 'p1' AND node->>'name' = 'Alice'" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: graph.search query exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi
    if [[ "${output}" != "1" ]]; then
        printf 'FAIL: graph.search result mismatch: expected=<1> actual=<%s>\n' "${output}" >&2
        return 1
    fi

    if output="$(run_sql -tAc "SELECT count(*) FROM graph.traverse('public.people'::regclass, 'p1', 1, hydrate := false) WHERE depth = 1 AND node_id = 'c1'" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: graph.traverse query exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi
    if [[ "${output}" != "1" ]]; then
        printf 'FAIL: graph.traverse result mismatch: expected=<1> actual=<%s>\n' "${output}" >&2
        return 1
    fi

    if output="$(run_sql -tAc "SELECT count(*) FROM graph.shortest_path('public.people'::regclass, 'p1', 'public.companies'::regclass, 'c1', hydrate := false) WHERE node_id = 'c1'" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: graph.shortest_path query exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi
    if [[ "${output}" != "1" ]]; then
        printf 'FAIL: graph.shortest_path result mismatch: expected=<1> actual=<%s>\n' "${output}" >&2
        return 1
    fi

    printf 'PASS: graph build, status, search, traversal and shortest path\n'
}

main() {
    local failures=0

    if ! start_postgres; then
        printf 'TESTS_FAILED: postgres failed to start\n' >&2
        return 1
    fi

    if ! test_identity_and_data_dir; then
        failures=$((failures + 1))
    fi
    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_core_graph_path; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
