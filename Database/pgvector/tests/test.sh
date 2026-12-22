#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

APP_NAME="pgvector"
PSQL=""
DB_USER="${POSTGRES_USER:-postgres}"
DB_NAME="${POSTGRES_DB:-${DB_USER}}"
PG_HOST="${PGHOST:-/var/run/postgresql}"
PG_PORT="${PGPORT:-5432}"
TEST_TABLE="pgvector_selftest"
TEST_PGDATA=""
PG_CTL_BIN=""

find_psql() {
    if ! PSQL="$(command -v psql 2>/dev/null)"; then
        printf 'FAIL: required client binary not found in PATH: psql\n' >&2
        return 1
    fi
    printf 'PASS: found psql at %s\n' "${PSQL}"
}

run_as_postgres() {
    if [ "$(id -u)" = '0' ]; then
        chroot --userspec=postgres:postgres / "$@"
    else
        "$@"
    fi
}

start_local_postgres() {
    local initdb_bin

    if ! initdb_bin="$(command -v initdb 2>/dev/null)"; then
        printf 'FAIL: initdb not found in PATH\n' >&2
        return 1
    fi
    if ! PG_CTL_BIN="$(command -v pg_ctl 2>/dev/null)"; then
        printf 'FAIL: pg_ctl not found in PATH\n' >&2
        return 1
    fi

    TEST_PGDATA="$(mktemp -d /tmp/pgvector-selftest.XXXXXX)" || return 1
    mkdir -p /var/run/postgresql
    if [ "$(id -u)" = '0' ]; then
        chown postgres:postgres "${TEST_PGDATA}" /var/run/postgresql
    fi
    chmod 700 "${TEST_PGDATA}"

    if ! run_as_postgres "${initdb_bin}" -D "${TEST_PGDATA}" -U "${DB_USER}" --auth=trust >/dev/null; then
        printf 'FAIL: initdb failed\n' >&2
        return 1
    fi
    if ! run_as_postgres "${PG_CTL_BIN}" -D "${TEST_PGDATA}" \
        -o "-c listen_addresses='' -k /var/run/postgresql -p ${PG_PORT}" -w start >/dev/null; then
        printf 'FAIL: PostgreSQL failed to start\n' >&2
        return 1
    fi
    cleanup_postgres() {
        if [ -n "${TEST_PGDATA}" ] && [ -d "${TEST_PGDATA}" ]; then
            run_as_postgres "${PG_CTL_BIN}" -D "${TEST_PGDATA}" -m fast -w stop >/dev/null 2>&1 || true
            rm -rf "${TEST_PGDATA}"
        fi
    }
    trap cleanup_postgres EXIT
}

run_sql() {
    local sql="$1" output rc=0

    if output="$("${PSQL}" -X -q -A -t -v ON_ERROR_STOP=1 \
        -h "${PG_HOST}" -p "${PG_PORT}" -U "${DB_USER}" -d "${DB_NAME}" \
        -c "${sql}" 2>&1)"; then
        printf '%s\n' "${output}"
        return 0
    else
        rc=$?
    fi

    printf 'FAIL: psql command exited %s\nHost: %s Port: %s User: %s Database: %s\nSQL: %s\nOutput:\n%s\n' \
        "${rc}" "${PG_HOST}" "${PG_PORT}" "${DB_USER}" "${DB_NAME}" "${sql}" "${output}" >&2
    return "${rc}"
}

test_version() {
    local output rc=0

    if ! run_sql "CREATE EXTENSION IF NOT EXISTS vector;" >/dev/null; then
        printf 'FAIL: CREATE EXTENSION vector failed\n' >&2
        return 1
    fi

    if output="$(run_sql "SELECT extversion FROM pg_extension WHERE extname = 'vector';")"; then
        :
    else
        rc=$?
        printf 'FAIL: extension version query exited %s\n' "${rc}" >&2
        return 1
    fi

    if [ "${output}" != "${EXPECTED_VERSION}" ]; then
        printf 'FAIL: %s version mismatch: expected=<%s> actual=<%s>\n' \
            "${APP_NAME}" "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: %s extension version is %s\n' "${APP_NAME}" "${output}"
}

test_vector_roundtrip() {
    local output rc=0

    if ! run_sql "DROP TABLE IF EXISTS ${TEST_TABLE}; CREATE TABLE ${TEST_TABLE} (id bigserial PRIMARY KEY, embedding vector(3)); INSERT INTO ${TEST_TABLE} (embedding) VALUES ('[1,2,3]'), ('[4,5,6]');" >/dev/null; then
        printf 'FAIL: creating table and inserting vectors failed\n' >&2
        return 1
    fi

    if output="$(run_sql "SELECT embedding::text FROM ${TEST_TABLE} WHERE id = 1;")"; then
        :
    else
        rc=$?
        printf 'FAIL: vector read-back query exited %s\n' "${rc}" >&2
        return 1
    fi
    if [ "${output}" != "[1,2,3]" ]; then
        printf 'FAIL: vector read-back mismatch: expected=<[1,2,3]> actual=<%s>\n' \
            "${output}" >&2
        return 1
    fi

    if output="$(run_sql "SELECT vector_dims(embedding) FROM ${TEST_TABLE} WHERE id = 1;")"; then
        :
    else
        rc=$?
        printf 'FAIL: vector_dims query exited %s\n' "${rc}" >&2
        return 1
    fi
    if [ "${output}" != "3" ]; then
        printf 'FAIL: vector_dims mismatch: expected=<3> actual=<%s>\n' \
            "${output}" >&2
        return 1
    fi

    printf 'PASS: vector values were stored and read back with 3 dimensions\n'
}

test_nearest_neighbor() {
    local output rc=0

    if output="$(run_sql "SELECT id FROM ${TEST_TABLE} ORDER BY embedding <-> '[3,1,2]' LIMIT 1;")"; then
        :
    else
        rc=$?
        printf 'FAIL: L2 nearest-neighbor query exited %s\n' "${rc}" >&2
        return 1
    fi

    if [ "${output}" != "1" ]; then
        printf 'FAIL: nearest neighbor mismatch: expected=<1> actual=<%s>\n' \
            "${output}" >&2
        return 1
    fi

    printf 'PASS: L2 distance nearest-neighbor query returned the closest vector\n'
}

run_index_check() {
    local index_kind="$1" index_name="$2" create_index_sql="$3"
    local extra_set="$4" output last_line

    if ! run_sql "DROP INDEX IF EXISTS ${index_name}; ${create_index_sql}" >/dev/null; then
        printf 'FAIL: creating %s index failed\n' "${index_kind}" >&2
        return 1
    fi

    if ! output="$(run_sql "SET enable_seqscan = off; ${extra_set} EXPLAIN (COSTS OFF) SELECT id FROM ${TEST_TABLE} ORDER BY embedding <-> '[3,1,2]' LIMIT 1; SELECT id FROM ${TEST_TABLE} ORDER BY embedding <-> '[3,1,2]' LIMIT 1;")"; then
        printf 'FAIL: %s indexed nearest-neighbor query failed\n' "${index_kind}" >&2
        return 1
    fi

    if [[ "${output}" != *"Index Scan using ${index_name}"* ]]; then
        printf 'FAIL: %s index was not used by the nearest-neighbor query\nPlan/output:\n%s\n' \
            "${index_kind}" "${output}" >&2
        return 1
    fi

    last_line="${output##*$'\n'}"
    if [ "${last_line}" != "1" ]; then
        printf 'FAIL: %s indexed nearest-neighbor result mismatch: expected=<1> actual=<%s>\n' \
            "${index_kind}" "${last_line}" >&2
        return 1
    fi

    printf 'PASS: %s index was used and returned the closest vector\n' "${index_kind}"
}

test_hnsw_index() {
    local output

    if ! output="$(run_index_check "HNSW" "pgvector_selftest_hnsw" \
        "CREATE INDEX pgvector_selftest_hnsw ON ${TEST_TABLE} USING hnsw (embedding vector_l2_ops);" \
        "SET hnsw.ef_search = 10;")"; then
        printf 'FAIL: HNSW index check failed\n' >&2
        return 1
    fi

    case "${output}" in
        *"PASS: HNSW index"*) printf '%s\n' "${output}" ;;
        *)
            printf 'FAIL: HNSW index verification did not report PASS\n' >&2
            return 1
            ;;
    esac
}

test_ivfflat_index() {
    local output

    if ! output="$(run_index_check "IVFFlat" "pgvector_selftest_ivfflat" \
        "DROP INDEX IF EXISTS pgvector_selftest_hnsw; CREATE INDEX pgvector_selftest_ivfflat ON ${TEST_TABLE} USING ivfflat (embedding vector_l2_ops) WITH (lists = 1);" \
        "SET ivfflat.probes = 1;")"; then
        printf 'FAIL: IVFFlat index check failed\n' >&2
        return 1
    fi

    case "${output}" in
        *"PASS: IVFFlat index"*) printf '%s\n' "${output}" ;;
        *)
            printf 'FAIL: IVFFlat index verification did not report PASS\n' >&2
            return 1
            ;;
    esac
}

main() {
    local failures=0

    if ! find_psql; then
        printf 'TESTS_FAILED: 1 failure(s)\n' >&2
        return 1
    fi

    if ! "${PSQL}" -X -q -h "${PG_HOST}" -p "${PG_PORT}" -U "${DB_USER}" -d "${DB_NAME}" -c 'SELECT 1' >/dev/null 2>&1; then
        if ! start_local_postgres; then
            printf 'TESTS_FAILED: 1 failure(s)\n' >&2
            return 1
        fi
    fi

    if test_version; then
        test_vector_roundtrip || failures=$((failures + 1))
        test_nearest_neighbor || failures=$((failures + 1))
        test_hnsw_index || failures=$((failures + 1))
        test_ivfflat_index || failures=$((failures + 1))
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
