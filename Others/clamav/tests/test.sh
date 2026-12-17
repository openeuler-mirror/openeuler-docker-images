#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

CLAMD="clamd"
CLAMDSCAN="clamdscan"
CLAMD_CONF="/etc/clamav/clamd.conf"
DB_DIR="/var/lib/clamav"
SIGNATURE_NAME="OeTest.Signature"
TEST_DB="${DB_DIR}/oe-qa-test.ndb"
WORKDIR=""
CLAMD_PID=""

cleanup() {
    set +e
    if [[ -n "${CLAMD_PID}" ]]; then
        kill "${CLAMD_PID}" 2>/dev/null
        wait "${CLAMD_PID}" 2>/dev/null
    fi
    rm -f "${TEST_DB}" /tmp/clamd.sock
    if [[ -n "${WORKDIR}" && -d "${WORKDIR}" ]]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

require_binary() {
    local name="$1"
    if ! command -v "${name}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found in PATH: %s\n' "${name}" >&2
        return 1
    fi
}

test_version() {
    local output rc=0

    require_binary "${CLAMD}" || return 1

    output="$("${CLAMD}" --version 2>&1)" || rc=$?
    if (( rc != 0 )); then
        printf 'FAIL: clamd --version exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "ClamAV ${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<ClamAV %s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${output}"
}

test_daemon_scan() {
    local payload clean clamd_log tcp_conf rc output
    local ready=0 i
    local clamav_uid proc_uid dir_owner dir_group dir_mode

    require_binary "${CLAMDSCAN}" || return 1
    require_binary "${CLAMD}" || return 1

    if [[ ! -d "${DB_DIR}" ]]; then
        printf 'FAIL: database directory missing: %s\n' "${DB_DIR}" >&2
        return 1
    fi

    WORKDIR="$(mktemp -d /tmp/clamav-functional.XXXXXX)"
    chmod 755 "${WORKDIR}"
    payload="${WORKDIR}/payload.bin"
    clean="${WORKDIR}/clean.txt"
    clamd_log="${WORKDIR}/clamd.log"
    tcp_conf="${WORKDIR}/clamdscan-tcp.conf"

    printf '%s' 'oe-clamav-functional-test-payload' > "${payload}"
    printf '%s\n' 'clean content' > "${clean}"
    chmod 644 "${payload}" "${clean}"
    printf '%s:0:0:%s\n' "${SIGNATURE_NAME}" \
        '6f652d636c616d61762d66756e6374696f6e616c2d746573742d7061796c6f6164' > "${TEST_DB}"
    chmod 644 "${TEST_DB}"

    "${CLAMD}" --foreground --config-file="${CLAMD_CONF}" >"${clamd_log}" 2>&1 &
    CLAMD_PID=$!

    for ((i = 0; i < 60; i++)); do
        if "${CLAMDSCAN}" --config-file="${CLAMD_CONF}" --ping 1 >/dev/null 2>&1; then
            ready=1
            break
        fi
        if ! kill -0 "${CLAMD_PID}" 2>/dev/null; then
            break
        fi
        sleep 1
    done

    if [[ "${ready}" -ne 1 ]]; then
        printf 'FAIL: clamd did not become ready within 60s\n' >&2
        if [[ -f "${clamd_log}" ]]; then
            printf 'clamd stdout/stderr:\n%s\n' "$(cat "${clamd_log}")" >&2
        fi
        if [[ -f /var/log/clamav/clamd.log ]]; then
            printf 'clamd log:\n%s\n' "$(cat /var/log/clamav/clamd.log)" >&2
        fi
        return 1
    fi

    clamav_uid="$(id -u clamav)"
    proc_uid=""
    while read -r key real_uid effective_uid _; do
        if [[ "${key}" == "Uid:" ]]; then
            proc_uid="${effective_uid}"
            break
        fi
    done < "/proc/${CLAMD_PID}/status"

    if [[ "${proc_uid}" != "${clamav_uid}" ]]; then
        printf 'FAIL: clamd effective uid <%s> does not match clamav uid <%s>\n' \
            "${proc_uid}" "${clamav_uid}" >&2
        return 1
    fi
    printf 'PASS: clamd runs as clamav (uid %s)\n' "${proc_uid}"

    dir_owner="$(stat -c '%U' "${DB_DIR}")"
    dir_group="$(stat -c '%G' "${DB_DIR}")"
    dir_mode="$(stat -c '%a' "${DB_DIR}")"
    if [[ "${dir_owner}" != "clamav" || "${dir_group}" != "clamav" ]]; then
        printf 'FAIL: %s owned by %s:%s, expected clamav:clamav\n' \
            "${DB_DIR}" "${dir_owner}" "${dir_group}" >&2
        return 1
    fi
    if (( (8#${dir_mode} & 8#200) == 0 )); then
        printf 'FAIL: %s is not writable by its owner (mode %s)\n' \
            "${DB_DIR}" "${dir_mode}" >&2
        return 1
    fi
    printf 'PASS: database directory %s owned by clamav:clamav and writable\n' "${DB_DIR}"

    rc=0
    output="$("${CLAMDSCAN}" --config-file="${CLAMD_CONF}" --no-summary "${payload}" 2>&1)" || rc=$?
    if (( rc != 1 )); then
        printf 'FAIL: clamdscan infected file exit %s (expected 1): %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi
    if [[ "${output}" != *"${SIGNATURE_NAME}"*" FOUND"* ]]; then
        printf 'FAIL: infected scan missing expected signature "<%s> FOUND": %s\n' \
            "${SIGNATURE_NAME}" "${output}" >&2
        return 1
    fi
    printf 'PASS: local socket scan detected %s\n' "${SIGNATURE_NAME}"

    rc=0
    output="$("${CLAMDSCAN}" --config-file="${CLAMD_CONF}" --no-summary "${clean}" 2>&1)" || rc=$?
    if (( rc != 0 )); then
        printf 'FAIL: clamdscan clean file exit %s (expected 0): %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi
    if [[ "${output}" != *"OK"* ]]; then
        printf 'FAIL: clean scan missing OK result: %s\n' "${output}" >&2
        return 1
    fi
    printf 'PASS: clean file scan reported OK\n'

    printf 'TCPSocket 3310\nTCPAddr 127.0.0.1\n' > "${tcp_conf}"
    rc=0
    output="$("${CLAMDSCAN}" --config-file="${tcp_conf}" --stream --no-summary "${payload}" 2>&1)" || rc=$?
    if (( rc != 1 )); then
        printf 'FAIL: TCP stream scan exit %s (expected 1): %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi
    if [[ "${output}" != *"${SIGNATURE_NAME}"*" FOUND"* ]]; then
        printf 'FAIL: TCP stream scan missing expected signature "<%s> FOUND": %s\n' \
            "${SIGNATURE_NAME}" "${output}" >&2
        return 1
    fi
    printf 'PASS: TCP stream scan over port 3310 detected %s\n' "${SIGNATURE_NAME}"
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_daemon_scan; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
