#!/bin/bash

if [ -z "${EXPECTED_VERSION:-}" ]; then
    printf 'FAIL: EXPECTED_VERSION is required\n' >&2
    exit 1
fi

BINARY="valkey-server"
CLI="valkey-cli"
PORT=6379
DATA_DIR="/data"
CONFIG_FILE="/etc/valkey/valkey.conf"
PIDFILE="/data/valkey-test.pid"
LOG_FILE="/tmp/valkey-test.log"
SERVER_STARTED=0
SERVER_LAUNCH_PID=""

valkey_cli() {
    "${CLI}" -h 127.0.0.1 -p "${PORT}" -t 5 "$@"
}

dump_server_log() {
    if [ -r "${LOG_FILE}" ]; then
        printf '%s\n' '--- valkey-server log ---' >&2
        if ! cat "${LOG_FILE}" >&2; then
            printf 'WARN: failed to read %s\n' "${LOG_FILE}" >&2
        fi
        printf '%s\n' '--- end valkey-server log ---' >&2
    fi
}

stop_server() {
    if [ "${SERVER_STARTED}" != "1" ]; then
        return 0
    fi
    local pid=""
    if [ -r "${PIDFILE}" ]; then
        if pid="$(cat "${PIDFILE}" 2>/dev/null)"; then
            :
        else
            pid=""
        fi
    fi
    if [ -z "${pid}" ]; then
        pid="${SERVER_LAUNCH_PID}"
    fi
    if [ -n "${pid}" ] && kill -0 "${pid}" 2>/dev/null; then
        if ! kill "${pid}" 2>/dev/null; then
            :
        fi
        local i
        for ((i = 1; i <= 10; i++)); do
            if ! kill -0 "${pid}" 2>/dev/null; then
                break
            fi
            sleep 1
        done
        if kill -0 "${pid}" 2>/dev/null; then
            if ! kill -9 "${pid}" 2>/dev/null; then
                :
            fi
        fi
    fi
    if [ -e "${PIDFILE}" ]; then
        if ! rm -f "${PIDFILE}" 2>/dev/null; then
            :
        fi
    fi
    return 0
}

trap 'stop_server' EXIT

wait_for_server() {
    local i output
    for ((i = 1; i <= 60; i++)); do
        if output="$(valkey_cli PING 2>/dev/null)"; then
            if [ "${output}" = "PONG" ]; then
                printf 'INFO: valkey-server ready on tcp/%s after %ss\n' "${PORT}" "${i}"
                return 0
            fi
        fi
        if [ -n "${SERVER_LAUNCH_PID}" ] && ! kill -0 "${SERVER_LAUNCH_PID}" 2>/dev/null; then
            printf 'FAIL: valkey-server exited before becoming ready\n' >&2
            dump_server_log
            return 1
        fi
        sleep 1
    done
    printf 'FAIL: valkey-server did not answer PING within 60s\n' >&2
    if output="$(valkey_cli PING 2>&1)"; then
        printf 'last PING output: %s\n' "${output}" >&2
    else
        printf 'last PING failed: %s\n' "${output}" >&2
    fi
    dump_server_log
    return 1
}

start_server() {
    local server_args=(
        "${CONFIG_FILE}"
        --port "${PORT}"
        --bind 127.0.0.1
        --protected-mode no
        --dir "${DATA_DIR}"
        --pidfile "${PIDFILE}"
        --daemonize no
    )
    if [ -e "${PIDFILE}" ]; then
        if ! rm -f "${PIDFILE}"; then
            printf 'FAIL: cannot remove stale pidfile %s\n' "${PIDFILE}" >&2
            return 1
        fi
    fi
    printf 'INFO: starting valkey-server\n'
    if [ "$(id -u)" = "0" ]; then
        if ! command -v chroot >/dev/null 2>&1; then
            printf 'FAIL: running as root but chroot is unavailable to switch to valkey user\n' >&2
            return 1
        fi
        chroot --userspec=valkey:valkey / "${BINARY}" "${server_args[@]}" >"${LOG_FILE}" 2>&1 &
    else
        "${BINARY}" "${server_args[@]}" >"${LOG_FILE}" 2>&1 &
    fi
    SERVER_LAUNCH_PID=$!
    SERVER_STARTED=1
    wait_for_server
}

test_binary_exists() {
    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${BINARY}" >&2
        return 1
    fi
    if ! command -v "${CLI}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${CLI}" >&2
        return 1
    fi
    printf 'PASS: binaries %s and %s exist\n' "${BINARY}" "${CLI}"
}

test_version() {
    local output rc reported=""
    if output="$("${BINARY}" --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: version command exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi
    if [[ "${output}" =~ ^Valkey\ server\ v=([^[:space:]]+) ]]; then
        reported="${BASH_REMATCH[1]}"
    fi
    if [ "${reported}" != "${EXPECTED_VERSION}" ]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s> raw=<%s>\n' \
            "${EXPECTED_VERSION}" "${reported}" "${output}" >&2
        return 1
    fi
    printf 'PASS: exact version %s\n' "${reported}"
}

test_ping() {
    local output rc
    if output="$(valkey_cli PING 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: valkey-cli PING exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi
    if [ "${output}" != "PONG" ]; then
        printf 'FAIL: PING reply mismatch: expected=<PONG> actual=<%s>\n' "${output}" >&2
        return 1
    fi
    printf 'PASS: PING returns PONG\n'
}

test_set_get() {
    local key="valkey-test-key-$$"
    local value="openeuler-valkey-roundtrip-value"
    local set_output rc get_output
    if set_output="$(valkey_cli SET "${key}" "${value}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: valkey-cli SET exited %s: %s\n' "${rc}" "${set_output}" >&2
        return 1
    fi
    if [ "${set_output}" != "OK" ]; then
        printf 'FAIL: SET reply mismatch: expected=<OK> actual=<%s>\n' "${set_output}" >&2
        return 1
    fi
    if get_output="$(valkey_cli GET "${key}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: valkey-cli GET exited %s: %s\n' "${rc}" "${get_output}" >&2
        return 1
    fi
    if [ "${get_output}" != "${value}" ]; then
        printf 'FAIL: GET reply mismatch: expected=<%s> actual=<%s>\n' \
            "${value}" "${get_output}" >&2
        return 1
    fi
    printf 'PASS: SET/GET round-trip through valkey protocol\n'
}

test_run_identity() {
    local pid="" uid="" expected_uid=""
    if [ -r "${PIDFILE}" ]; then
        if pid="$(cat "${PIDFILE}" 2>/dev/null)"; then
            :
        else
            pid=""
        fi
    fi
    if [ -z "${pid}" ]; then
        printf 'FAIL: cannot determine valkey-server pid from %s\n' "${PIDFILE}" >&2
        return 1
    fi
    if ! expected_uid="$(id -u valkey 2>/dev/null)"; then
        printf 'FAIL: valkey user does not exist in the image\n' >&2
        return 1
    fi
    if [ ! -r "/proc/${pid}/status" ]; then
        printf 'FAIL: cannot read /proc/%s/status\n' "${pid}" >&2
        return 1
    fi
    while read -r field value _; do
        if [ "${field}" = "Uid:" ]; then
            uid="${value}"
            break
        fi
    done < "/proc/${pid}/status"
    if [ "${uid}" != "${expected_uid}" ] || [ "${uid}" = "0" ]; then
        printf 'FAIL: valkey-server uid mismatch: expected valkey uid <%s> (non-root), actual=<%s>\n' \
            "${expected_uid}" "${uid}" >&2
        return 1
    fi
    printf 'PASS: valkey-server runs as valkey uid %s\n' "${uid}"
}

test_data_dir() {
    local probe="${DATA_DIR}/.valkey-test-probe-$$"
    local output rc
    if [ ! -s "${PIDFILE}" ]; then
        printf 'FAIL: valkey-server did not write pidfile in %s\n' "${DATA_DIR}" >&2
        return 1
    fi
    if [ "$(id -u)" = "0" ]; then
        if ! chroot --userspec=valkey:valkey / /bin/bash -c "printf '%s' 'valkey-data-probe' > '${probe}'"; then
            printf 'FAIL: valkey user cannot write to %s\n' "${DATA_DIR}" >&2
            return 1
        fi
        if output="$(chroot --userspec=valkey:valkey / /bin/bash -c "cat '${probe}'" 2>&1)"; then
            :
        else
            rc=$?
            printf 'FAIL: valkey user cannot read probe file in %s (exit %s): %s\n' \
                "${DATA_DIR}" "${rc}" "${output}" >&2
            return 1
        fi
        if ! chroot --userspec=valkey:valkey / /bin/bash -c "rm -f '${probe}'"; then
            printf 'FAIL: valkey user cannot remove probe file in %s\n' "${DATA_DIR}" >&2
            return 1
        fi
    else
        if ! printf '%s' 'valkey-data-probe' > "${probe}"; then
            printf 'FAIL: cannot write to %s\n' "${DATA_DIR}" >&2
            return 1
        fi
        if output="$(cat "${probe}" 2>&1)"; then
            :
        else
            rc=$?
            printf 'FAIL: cannot read probe file in %s (exit %s): %s\n' \
                "${DATA_DIR}" "${rc}" "${output}" >&2
            return 1
        fi
        if ! rm -f "${probe}"; then
            printf 'FAIL: cannot remove probe file in %s\n' "${DATA_DIR}" >&2
            return 1
        fi
    fi
    if [ "${output}" != "valkey-data-probe" ]; then
        printf 'FAIL: data dir probe mismatch: expected=<valkey-data-probe> actual=<%s>\n' \
            "${output}" >&2
        return 1
    fi
    printf 'PASS: %s is writable and readable by the runtime user\n' "${DATA_DIR}"
}

main() {
    local failures=0

    if ! test_binary_exists; then
        failures=$((failures + 1))
    fi
    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! start_server; then
        failures=$((failures + 1))
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi
    if ! test_ping; then
        failures=$((failures + 1))
    fi
    if ! test_set_get; then
        failures=$((failures + 1))
    fi
    if ! test_run_identity; then
        failures=$((failures + 1))
    fi
    if ! test_data_dir; then
        failures=$((failures + 1))
    fi

    if ((failures > 0)); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
