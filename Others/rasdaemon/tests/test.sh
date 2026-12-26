#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

RASDAEMON_BIN="/usr/sbin/rasdaemon"
RAS_MC_CTL_BIN="/usr/sbin/ras-mc-ctl"
DEFAULT_DB_PATH="/var/lib/rasdaemon/ras-mc_event.db"
WORK_DIR=""
SERVER_PID=""
DB_OUTPUT=""
DB_RC=0

unset RAS_SQLITE3_DATABASE
unset RASDAEMON_DB_BACKEND

cleanup() {
    if [[ -n "${SERVER_PID}" ]]; then
        if kill -0 "${SERVER_PID}" 2>/dev/null; then
            kill "${SERVER_PID}" 2>/dev/null
        fi
        wait "${SERVER_PID}" 2>/dev/null
        SERVER_PID=""
    fi
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

run_db_command() {
    local db_path="$1"
    local stderr_file="$2"
    shift 2

    DB_OUTPUT=""
    DB_RC=0
    if [[ -n "${db_path}" ]]; then
        if DB_OUTPUT="$(RAS_SQLITE3_DATABASE="${db_path}" "${RAS_MC_CTL_BIN}" \
            --config /dev/null database "$@" 2>"${stderr_file}")"; then
            DB_RC=0
        else
            DB_RC=$?
        fi
    else
        if DB_OUTPUT="$("${RAS_MC_CTL_BIN}" \
            --config /dev/null database "$@" 2>"${stderr_file}")"; then
            DB_RC=0
        else
            DB_RC=$?
        fi
    fi
}

insert_fixture_event() {
    local db_path="$1"

    python3 - "${db_path}" <<'PY'
import sqlite3
import sys

conn = sqlite3.connect(sys.argv[1])
try:
    conn.execute(
        "INSERT INTO mc_event (timestamp, err_count, err_type, err_msg, label, "
        "mc, top_layer, middle_layer, lower_layer, address, grain, syndrome, "
        "driver_detail) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)",
        (
            "2026-08-27 09:01:50 +0000",
            3,
            "corrected",
            "test-error",
            "DIMM_A1",
            0,
            0,
            0,
            0,
            0,
            0,
            0,
            "test-driver",
        ),
    )
    conn.commit()
finally:
    conn.close()
PY
}

assert_create_index_json() {
    local output="$1"
    local expected="$2"

    python3 -c '
import json
import sys

doc = json.loads(sys.argv[1])
expected = json.loads(sys.argv[2])
assert doc["format_version"] == 1, doc
assert doc["mode"] == "create-index", doc
assert doc["created_indexes"] == expected, doc
' "${output}" "${expected}"
}

assert_errors_fixture_json() {
    local output="$1"

    python3 -c '
import json
import sys
from datetime import datetime

doc = json.loads(sys.argv[1])
assert doc["format_version"] == 1, doc
assert doc["mode"] == "errors", doc
records = doc["records"]
assert len(records) == 1, records
record = records[0]
assert record["table"] == "mc_event", record
timestamp = record["timestamp"]
if isinstance(timestamp, str):
    try:
        parsed = datetime.fromisoformat(timestamp.replace("Z", "+00:00"))
    except ValueError:
        parsed = datetime.strptime(timestamp, "%Y-%m-%d %H:%M:%S %z")
else:
    raise AssertionError(timestamp)
expected = datetime.strptime(
    "2026-08-27 09:01:50 +0000", "%Y-%m-%d %H:%M:%S %z"
)
assert parsed == expected, (timestamp, expected)
assert record["fields"] == {
    "id": 1,
    "err_count": 3,
    "err_type": "corrected",
    "err_msg": "test-error",
    "label": "DIMM_A1",
    "mc": 0,
    "top_layer": 0,
    "middle_layer": 0,
    "lower_layer": 0,
    "address": 0,
    "grain": 0,
    "syndrome": 0,
    "driver_detail": "test-driver",
}, record["fields"]
' "${output}"
}

assert_count_json() {
    local output="$1"
    local expected_count="$2"

    python3 -c '
import json
import sys

doc = json.loads(sys.argv[1])
expected_count = int(sys.argv[2])
assert doc["format_version"] == 1, doc
assert doc["mode"] == "count", doc
groups = doc["groups"]
assert len(groups) == 1, groups
assert groups[0] == {"values": {}, "count": expected_count}, groups
' "${output}" "${expected_count}"
}

test_rasdaemon_version() {
    local output rc

    if [[ ! -x "${RASDAEMON_BIN}" ]]; then
        printf 'FAIL: rasdaemon binary is not executable: %s\n' \
            "${RASDAEMON_BIN}" >&2
        return 1
    fi

    if output="$("${RASDAEMON_BIN}" --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: rasdaemon --version exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "rasdaemon ${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: rasdaemon version mismatch: expected=<rasdaemon %s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: rasdaemon reports exact version: %s\n' "${output}"
}

test_rasmcctl_version() {
    local output rc

    if [[ ! -x "${RAS_MC_CTL_BIN}" ]]; then
        printf 'FAIL: ras-mc-ctl binary is not executable: %s\n' \
            "${RAS_MC_CTL_BIN}" >&2
        return 1
    fi

    if output="$("${RAS_MC_CTL_BIN}" --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: ras-mc-ctl --version exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "ras-mc-ctl ${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: ras-mc-ctl version mismatch: expected=<ras-mc-ctl %s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: ras-mc-ctl reports exact version: %s\n' "${output}"
}

test_daemon_default_data_path() {
    local daemon_log probe tracefs_mount tracefs_usable
    local dev mountpoint fstype rest waited rc
    local stderr_file

    if [[ ! -d /var/lib/rasdaemon ]]; then
        printf 'FAIL: persistent directory missing: /var/lib/rasdaemon\n' >&2
        return 1
    fi

    probe="/var/lib/rasdaemon/.write-test.$$"
    if ! printf 'probe' > "${probe}" 2>/dev/null; then
        printf 'FAIL: /var/lib/rasdaemon is not writable\n' >&2
        return 1
    fi
    if [[ "$(cat "${probe}" 2>/dev/null)" != "probe" ]]; then
        rm -f "${probe}"
        printf 'FAIL: write/read probe failed in /var/lib/rasdaemon\n' >&2
        return 1
    fi
    rm -f "${probe}"

    WORK_DIR="$(mktemp -d)"
    daemon_log="${WORK_DIR}/rasdaemon.log"
    stderr_file="${WORK_DIR}/rasmcctl-default.err"

    rm -f "${DEFAULT_DB_PATH}" "${DEFAULT_DB_PATH}-wal" "${DEFAULT_DB_PATH}-shm"

    "${RASDAEMON_BIN}" -f -r >"${daemon_log}" 2>&1 &
    SERVER_PID=$!

    for ((waited = 0; waited < 50; waited++)); do
        if [[ -f "${DEFAULT_DB_PATH}" ]]; then
            break
        fi
        if ! kill -0 "${SERVER_PID}" 2>/dev/null; then
            break
        fi
        sleep 0.2
    done

    if [[ ! -f "${DEFAULT_DB_PATH}" ]]; then
        if kill -0 "${SERVER_PID}" 2>/dev/null; then
            printf 'FAIL: rasdaemon did not create default database %s\n' \
                "${DEFAULT_DB_PATH}" >&2
        else
            wait "${SERVER_PID}" 2>/dev/null
            rc=$?
            printf 'FAIL: rasdaemon exited before creating %s (rc=%s): %s\n' \
                "${DEFAULT_DB_PATH}" "${rc}" "$(cat "${daemon_log}")" >&2
        fi
        return 1
    fi

    tracefs_mount=""
    while read -r dev mountpoint fstype rest; do
        if [[ "${fstype}" == "tracefs" ]]; then
            tracefs_mount="${mountpoint}"
            break
        fi
    done < /proc/mounts

    tracefs_usable=0
    if [[ -n "${tracefs_mount}" && -d "${tracefs_mount}" && -w "${tracefs_mount}" ]]; then
        tracefs_usable=1
    fi

    if (( tracefs_usable == 1 )); then
        for ((waited = 0; waited < 5; waited++)); do
            if ! kill -0 "${SERVER_PID}" 2>/dev/null; then
                break
            fi
            sleep 1
        done
        if ! kill -0 "${SERVER_PID}" 2>/dev/null; then
            wait "${SERVER_PID}" 2>/dev/null
            rc=$?
            printf 'FAIL: rasdaemon exited during startup with tracefs at %s (rc=%s): %s\n' \
                "${tracefs_mount}" "${rc}" "$(cat "${daemon_log}")" >&2
            return 1
        fi
    fi

    if kill -0 "${SERVER_PID}" 2>/dev/null; then
        kill "${SERVER_PID}" 2>/dev/null
    fi
    wait "${SERVER_PID}" 2>/dev/null
    SERVER_PID=""

    run_db_command "" "${stderr_file}" --create-index --table mc_event --json
    if (( DB_RC != 0 )); then
        printf 'FAIL: default database --create-index exited %s: stdout=<%s> stderr=<%s>\n' \
            "${DB_RC}" "${DB_OUTPUT}" "$(cat "${stderr_file}")" >&2
        return 1
    fi
    if ! assert_create_index_json "${DB_OUTPUT}" '[]'; then
        printf 'FAIL: default database create-index did not observe daemon-created timestamp index: %s\n' \
            "${DB_OUTPUT}" >&2
        return 1
    fi

    if ! insert_fixture_event "${DEFAULT_DB_PATH}"; then
        printf 'FAIL: failed to insert fixture row into default database: %s\n' \
            "${DEFAULT_DB_PATH}" >&2
        return 1
    fi

    run_db_command "" "${stderr_file}" --errors --table mc_event --json
    if (( DB_RC != 0 )); then
        printf 'FAIL: default database --errors exited %s: stdout=<%s> stderr=<%s>\n' \
            "${DB_RC}" "${DB_OUTPUT}" "$(cat "${stderr_file}")" >&2
        return 1
    fi
    if ! assert_errors_fixture_json "${DB_OUTPUT}"; then
        printf 'FAIL: default database --errors JSON did not contain fixture record: %s\n' \
            "${DB_OUTPUT}" >&2
        return 1
    fi

    run_db_command "" "${stderr_file}" --count --table mc_event --corrected --json
    if (( DB_RC != 0 )); then
        printf 'FAIL: default database --count --corrected exited %s: stdout=<%s> stderr=<%s>\n' \
            "${DB_RC}" "${DB_OUTPUT}" "$(cat "${stderr_file}")" >&2
        return 1
    fi
    if ! assert_count_json "${DB_OUTPUT}" 1; then
        printf 'FAIL: default database corrected count JSON mismatch: %s\n' \
            "${DB_OUTPUT}" >&2
        return 1
    fi

    rm -rf "${WORK_DIR}"
    WORK_DIR=""

    if (( tracefs_usable == 1 )); then
        printf 'PASS: rasdaemon CMD starts and initializes default database path %s\n' \
            "${DEFAULT_DB_PATH}"
    else
        printf 'PASS: rasdaemon initializes default database path %s (tracefs unavailable in test container)\n' \
            "${DEFAULT_DB_PATH}"
    fi
}

create_fixture_db() {
    local db_path="$1"

    python3 - "${db_path}" <<'PY'
import sqlite3
import sys

conn = sqlite3.connect(sys.argv[1])
try:
    conn.execute(
        "CREATE TABLE mc_event ("
        "id INTEGER PRIMARY KEY, "
        "timestamp TEXT NOT NULL, "
        "err_count INTEGER, "
        "err_type TEXT, "
        "err_msg TEXT, "
        "label TEXT, "
        "mc INTEGER, "
        "top_layer INTEGER, "
        "middle_layer INTEGER, "
        "lower_layer INTEGER, "
        "address INTEGER, "
        "grain INTEGER, "
        "syndrome INTEGER, "
        "driver_detail TEXT)"
    )
    conn.commit()
finally:
    conn.close()
PY
    insert_fixture_event "${db_path}"
}

test_database_data_path() {
    local db_path stderr_file

    WORK_DIR="$(mktemp -d)"
    db_path="${WORK_DIR}/ras-mc-event.db"
    stderr_file="${WORK_DIR}/rasmcctl.err"

    if ! create_fixture_db "${db_path}"; then
        printf 'FAIL: failed to create SQLite fixture database: %s\n' \
            "${db_path}" >&2
        return 1
    fi

    run_db_command "${db_path}" "${stderr_file}" --create-index --table mc_event --json
    if (( DB_RC != 0 )); then
        printf 'FAIL: database --create-index exited %s: stdout=<%s> stderr=<%s>\n' \
            "${DB_RC}" "${DB_OUTPUT}" "$(cat "${stderr_file}")" >&2
        return 1
    fi
    if ! assert_create_index_json "${DB_OUTPUT}" '["idx_mc_event_timestamp"]'; then
        printf 'FAIL: create-index JSON result mismatch: %s\n' "${DB_OUTPUT}" >&2
        return 1
    fi

    run_db_command "${db_path}" "${stderr_file}" --create-index --table mc_event --json
    if (( DB_RC != 0 )); then
        printf 'FAIL: repeated database --create-index exited %s: stdout=<%s> stderr=<%s>\n' \
            "${DB_RC}" "${DB_OUTPUT}" "$(cat "${stderr_file}")" >&2
        return 1
    fi
    if ! assert_create_index_json "${DB_OUTPUT}" '[]'; then
        printf 'FAIL: repeated create-index did not observe persisted index: %s\n' \
            "${DB_OUTPUT}" >&2
        return 1
    fi

    run_db_command "${db_path}" "${stderr_file}" --errors --table mc_event --json
    if (( DB_RC != 0 )); then
        printf 'FAIL: database --errors exited %s: stdout=<%s> stderr=<%s>\n' \
            "${DB_RC}" "${DB_OUTPUT}" "$(cat "${stderr_file}")" >&2
        return 1
    fi
    if ! assert_errors_fixture_json "${DB_OUTPUT}"; then
        printf 'FAIL: database --errors JSON did not contain expected fixture record: %s\n' \
            "${DB_OUTPUT}" >&2
        return 1
    fi

    run_db_command "${db_path}" "${stderr_file}" --count --table mc_event --corrected --json
    if (( DB_RC != 0 )); then
        printf 'FAIL: database --count --corrected exited %s: stdout=<%s> stderr=<%s>\n' \
            "${DB_RC}" "${DB_OUTPUT}" "$(cat "${stderr_file}")" >&2
        return 1
    fi
    if ! assert_count_json "${DB_OUTPUT}" 1; then
        printf 'FAIL: corrected count JSON mismatch: %s\n' "${DB_OUTPUT}" >&2
        return 1
    fi

    run_db_command "${db_path}" "${stderr_file}" --count --table mc_event --uncorrected --json
    if (( DB_RC != 0 )); then
        printf 'FAIL: database --count --uncorrected exited %s: stdout=<%s> stderr=<%s>\n' \
            "${DB_RC}" "${DB_OUTPUT}" "$(cat "${stderr_file}")" >&2
        return 1
    fi
    if ! assert_count_json "${DB_OUTPUT}" 0; then
        printf 'FAIL: uncorrected count JSON mismatch: %s\n' "${DB_OUTPUT}" >&2
        return 1
    fi

    printf 'PASS: ras-mc-ctl database write/read, timestamp, and severity count path works\n'
}

main() {
    local failures=0

    if ! test_rasdaemon_version; then
        failures=$((failures + 1))
    fi
    if ! test_rasmcctl_version; then
        failures=$((failures + 1))
    fi
    if ! test_daemon_default_data_path; then
        failures=$((failures + 1))
    fi
    if ! test_database_data_path; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
