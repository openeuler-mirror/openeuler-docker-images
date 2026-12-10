#!/bin/bash
set -euo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

# Values are derived from Database/mongodb/9.0.9/24.03-lts-sp4/Dockerfile:
#   ENTRYPOINT ["mongod", "--bind_ip_all"], EXPOSE 27017, USER mongodb,
#   VOLUME /data/db, HOME=/var/lib/mongodb and the mongosh HEALTHCHECK that
#   connects to 127.0.0.1:27017.
BINARY="mongod"
CLIENT="mongosh"
HOST="127.0.0.1"
PORT="27017"
DATA_DIR="/data/db"
# serverSelectionTimeoutMS bounds client-side connection waits so the test
# never blocks indefinitely on an unresponsive server.
MONGO_URI="mongodb://${HOST}:${PORT}/?serverSelectionTimeoutMS=15000"
# Short timeout used by the readiness probe so polling stays fast.
PROBE_URI="mongodb://${HOST}:${PORT}/?serverSelectionTimeoutMS=1000&connectTimeoutMS=1000"

WORK_DIR=""
MONGO_PID=""
MONGO_LOG=""
STARTED_SERVER=0

cleanup() {
    if [ -n "${WORK_DIR}" ] && [ -d "${WORK_DIR}" ]; then
        rm -rf "${WORK_DIR}"
    fi
}

stop_server() {
    # Only tear down a mongod that this script started; a server launched by
    # the image ENTRYPOINT must be left untouched.
    if [ "${STARTED_SERVER}" != "1" ]; then
        return 0
    fi
    if [ -n "${MONGO_PID}" ] && kill -0 "${MONGO_PID}" 2>/dev/null; then
        kill -TERM "${MONGO_PID}" 2>/dev/null || true
        local i
        for ((i = 1; i <= 30; i++)); do
            kill -0 "${MONGO_PID}" 2>/dev/null || break
            sleep 1
        done
        kill -KILL "${MONGO_PID}" 2>/dev/null || true
    fi
    if [ -n "${MONGO_PID}" ]; then
        wait "${MONGO_PID}" 2>/dev/null || true
    fi
    if [ -n "${MONGO_LOG}" ]; then
        rm -f "${MONGO_LOG}" 2>/dev/null || true
    fi
    return 0
}

trap 'stop_server; cleanup' EXIT

find_mongod_pid() {
    local d
    for d in /proc/[0-9]*; do
        if [ -r "${d}/comm" ] && [ "$(cat "${d}/comm" 2>/dev/null)" = "${BINARY}" ]; then
            printf '%s' "${d##*/}"
            return 0
        fi
    done
    return 1
}

port_open() {
    (exec 3<>"/dev/tcp/${HOST}/${PORT}") 2>/dev/null
}

server_ready() {
    local out
    out="$("${CLIENT}" --quiet "${PROBE_URI}" --eval 'db.adminCommand({ping:1}).ok' 2>/dev/null)" || return 1
    [ "${out}" = "1" ]
}

wait_for_server() {
    local timeout="$1" i

    for ((i = 1; i <= timeout; i++)); do
        if port_open && server_ready; then
            printf 'PASS: mongod is accepting connections on %s:%s\n' "${HOST}" "${PORT}"
            return 0
        fi
        if [ "${STARTED_SERVER}" = "1" ] && [ -n "${MONGO_PID}" ] \
            && ! kill -0 "${MONGO_PID}" 2>/dev/null; then
            printf 'FAIL: mongod exited before accepting connections\n' >&2
            if [ -n "${MONGO_LOG}" ] && [ -s "${MONGO_LOG}" ]; then
                printf 'mongod log:\n' >&2
                cat "${MONGO_LOG}" >&2
            fi
            return 1
        fi
        sleep 1
    done

    printf 'FAIL: mongod did not accept connections on %s:%s within %ss\n' \
        "${HOST}" "${PORT}" "${timeout}" >&2
    if [ -n "${MONGO_LOG}" ] && [ -s "${MONGO_LOG}" ]; then
        printf 'mongod log:\n' >&2
        cat "${MONGO_LOG}" >&2
    fi
    return 1
}

start_server() {
    # The image's ENTRYPOINT already runs "mongod --bind_ip_all", but the test
    # runner may override it with bash to execute this script, so start the
    # daemon here when it is not running and reuse it otherwise.
    if server_ready; then
        printf 'INFO: reusing already running mongod\n'
        return 0
    fi

    local existing
    if existing="$(find_mongod_pid)"; then
        printf 'INFO: detected starting mongod (pid %s), waiting for it\n' "${existing}"
        wait_for_server 60
        return
    fi

    MONGO_LOG="$(mktemp "/tmp/mongod-selftest.XXXXXX.log" 2>/dev/null)" \
        || MONGO_LOG="/tmp/mongod-selftest.$$.log"
    printf 'INFO: starting mongod on %s:%s with dbpath %s\n' \
        "${HOST}" "${PORT}" "${DATA_DIR}"
    "${BINARY}" --dbpath "${DATA_DIR}" --bind_ip "${HOST}" --port "${PORT}" \
        >"${MONGO_LOG}" 2>&1 &
    MONGO_PID=$!
    STARTED_SERVER=1

    wait_for_server 60
}

test_binaries() {
    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found in PATH: %s\n' "${BINARY}" >&2
        return 1
    fi
    if ! command -v "${CLIENT}" >/dev/null 2>&1; then
        printf 'FAIL: client not found in PATH: %s\n' "${CLIENT}" >&2
        return 1
    fi
    printf 'PASS: binaries present: %s, %s\n' "${BINARY}" "${CLIENT}"
}

test_version() {
    local out first reported rc=0

    if out="$("${BINARY}" --version 2>/dev/null)"; then
        :
    else
        rc=$?
        printf 'FAIL: %s --version exited %s\n' "${BINARY}" "${rc}" >&2
        return 1
    fi

    first="${out%%$'\n'*}"
    if [[ "${first}" =~ ^db\ version\ v([^[:space:]]+)$ ]]; then
        reported="${BASH_REMATCH[1]}"
    else
        printf 'FAIL: unexpected version line: <%s>\n' "${first}" >&2
        return 1
    fi

    if [ "${reported}" != "${EXPECTED_VERSION}" ]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${reported}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${reported}"
}

setup_workdir() {
    if ! WORK_DIR="$(mktemp -d "/tmp/mongodb-selftest.XXXXXX" 2>/dev/null)"; then
        printf 'FAIL: cannot create a temporary working directory\n' >&2
        return 1
    fi
}

run_mongo_eval() {
    local js="$1" out rc=0 errlog="${WORK_DIR}/mongosh-stderr"

    out="$("${CLIENT}" --quiet "${MONGO_URI}" --eval "${js}" 2>"${errlog}")" || rc=$?
    if [ "${rc}" -ne 0 ]; then
        printf 'FAIL: mongosh command exited %s\n' "${rc}" >&2
        if [ -s "${errlog}" ]; then
            printf 'mongosh stderr:\n' >&2
            cat "${errlog}" >&2
        fi
        return "${rc}"
    fi

    printf '%s' "${out}"
    return 0
}

test_data_dir() {
    local probe="${DATA_DIR}/.oe-mongodb-selftest.$$"
    local marker="openeuler-mongodb-persistence"
    local readback

    if ! printf '%s\n' "${marker}" > "${probe}"; then
        printf 'FAIL: cannot create a working file under %s\n' "${DATA_DIR}" >&2
        return 1
    fi
    printf 'PASS: data directory %s is writable\n' "${DATA_DIR}"

    if ! readback="$(cat "${probe}")"; then
        rm -f "${probe}" 2>/dev/null || true
        printf 'FAIL: cannot read back from data dir %s\n' "${DATA_DIR}" >&2
        return 1
    fi
    rm -f "${probe}" 2>/dev/null || true

    if [ "${readback}" != "${marker}" ]; then
        printf 'FAIL: data dir read-back mismatch: expected=<%s> actual=<%s>\n' \
            "${marker}" "${readback}" >&2
        return 1
    fi

    printf 'PASS: data dir %s accepts writes and reads them back\n' "${DATA_DIR}"
}

test_ping() {
    local out

    if ! out="$(run_mongo_eval 'db.adminCommand({ping:1}).ok')"; then
        printf 'FAIL: ping could not be executed against %s\n' "${MONGO_URI}" >&2
        return 1
    fi
    if [ "${out}" != "1" ]; then
        printf 'FAIL: ping .ok expected=<1> actual=<%s>\n' "${out}" >&2
        return 1
    fi

    printf 'PASS: mongod answered ping with ok=1 over the wire protocol\n'
}

test_write_then_read() {
    local js out
    local expected="openeuler-mongodb"
    js='const c = db.getSiblingDB("oe_selftest").probe; c.drop(); c.insertOne({_id: "key", value: "openeuler-mongodb"}); const doc = c.findOne({_id: "key"}); c.drop(); print(doc.value);'

    if ! out="$(run_mongo_eval "${js}")"; then
        printf 'FAIL: insert/find round-trip command failed\n' >&2
        return 1
    fi
    if [ "${out}" != "${expected}" ]; then
        printf 'FAIL: write-then-read mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${out}" >&2
        return 1
    fi

    printf 'PASS: inserted document was read back from mongod\n'
}

test_runtime_identity() {
    local pid="" uid expected_uid="" owner

    if ! pid="$(find_mongod_pid)"; then
        printf 'FAIL: cannot locate a running %s process under /proc\n' "${BINARY}" >&2
        return 1
    fi
    if [ ! -r "/proc/${pid}/status" ]; then
        printf 'FAIL: cannot read /proc/%s/status\n' "${pid}" >&2
        return 1
    fi

    if ! uid="$(grep -m1 '^Uid:' "/proc/${pid}/status" | tr -s '[:blank:]' ' ' | cut -d' ' -f2)"; then
        printf 'FAIL: could not determine uid of %s (pid %s)\n' "${BINARY}" "${pid}" >&2
        return 1
    fi
    if [ -z "${uid}" ]; then
        printf 'FAIL: empty uid for %s (pid %s)\n' "${BINARY}" "${pid}" >&2
        return 1
    fi
    if [ "${uid}" = "0" ]; then
        printf 'FAIL: %s is running as root (uid 0); Dockerfile sets USER mongodb\n' "${BINARY}" >&2
        return 1
    fi

    if ! expected_uid="$(grep -m1 '^mongodb:' /etc/passwd | cut -d: -f3)"; then
        printf 'FAIL: user "mongodb" not found in /etc/passwd\n' >&2
        return 1
    fi
    if [ "${uid}" != "${expected_uid}" ]; then
        printf 'FAIL: %s runs as uid %s but the mongodb user is uid %s\n' \
            "${BINARY}" "${uid}" "${expected_uid}" >&2
        return 1
    fi

    if ! owner="$(stat -c '%u' "${DATA_DIR}")"; then
        printf 'FAIL: cannot stat data dir %s\n' "${DATA_DIR}" >&2
        return 1
    fi
    if [ "${owner}" != "${uid}" ]; then
        printf 'FAIL: data dir %s owned by uid %s; mongod runs as uid %s\n' \
            "${DATA_DIR}" "${owner}" "${uid}" >&2
        return 1
    fi

    printf 'PASS: %s runs as non-root mongodb uid %s and owns %s\n' \
        "${BINARY}" "${uid}" "${DATA_DIR}"
}

main() {
    local failures=0

    test_binaries || failures=$((failures + 1))
    test_version || failures=$((failures + 1))

    if setup_workdir; then
        test_data_dir || failures=$((failures + 1))
        if start_server; then
            test_ping || failures=$((failures + 1))
            test_write_then_read || failures=$((failures + 1))
            test_runtime_identity || failures=$((failures + 1))
        else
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
