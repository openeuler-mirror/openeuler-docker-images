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

WORK_DIR=""

cleanup() {
    if [ -n "${WORK_DIR}" ] && [ -d "${WORK_DIR}" ]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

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
    if ! mkdir -p "${DATA_DIR}/.oe-mongodb-selftest.$$" 2>/dev/null; then
        printf 'FAIL: cannot create a working directory under %s\n' "${DATA_DIR}" >&2
        return 1
    fi
    WORK_DIR="${DATA_DIR}/.oe-mongodb-selftest.$$"
    printf 'PASS: data directory %s is writable\n' "${DATA_DIR}"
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
    local probe="${WORK_DIR}/probe.txt"
    local marker="openeuler-mongodb-persistence"
    local readback

    if ! printf '%s\n' "${marker}" > "${probe}"; then
        printf 'FAIL: cannot write into data dir %s\n' "${DATA_DIR}" >&2
        return 1
    fi
    if ! readback="$(cat "${probe}")"; then
        printf 'FAIL: cannot read back from data dir %s\n' "${DATA_DIR}" >&2
        return 1
    fi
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
    local d pid="" uid expected_uid="" owner

    for d in /proc/[0-9]*; do
        if [ -r "${d}/comm" ] && [ "$(cat "${d}/comm" 2>/dev/null)" = "${BINARY}" ]; then
            pid="${d##*/}"
            break
        fi
    done
    if [ -z "${pid}" ]; then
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
        test_ping || failures=$((failures + 1))
        test_write_then_read || failures=$((failures + 1))
    else
        failures=$((failures + 1))
    fi

    test_runtime_identity || failures=$((failures + 1))

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
