#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

RSPAMD_BIN="/usr/bin/rspamd"
RSPAMADM_BIN="/usr/bin/rspamadm"
RSPAMC_BIN="/usr/bin/rspamc"
NORMAL_ADDR="127.0.0.1:11333"
CONTROLLER_ADDR="127.0.0.1:11334"
EXPECTED_USER="_rspamd"
DATA_DIR="/var/lib/rspamd"

WORK_DIR=""
DATA_PROBE=""
SERVER_PID=""

cleanup() {
    if [[ -n "${SERVER_PID}" ]]; then
        kill -TERM "${SERVER_PID}" 2>/dev/null
        for ((i = 0; i < 100; i++)); do
            if ! kill -0 "${SERVER_PID}" 2>/dev/null; then
                break
            fi
            sleep 0.1
        done
        if kill -0 "${SERVER_PID}" 2>/dev/null; then
            kill -KILL "${SERVER_PID}" 2>/dev/null
        fi
        wait "${SERVER_PID}" 2>/dev/null
    fi
    if [[ -n "${DATA_PROBE}" && -e "${DATA_PROBE}" ]]; then
        rm -f "${DATA_PROBE}" 2>/dev/null
    fi
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
    return 0
}
trap cleanup EXIT

probe_ready() {
    local line
    local response=""

    if ! { exec 3<>/dev/tcp/127.0.0.1/11334; } 2>/dev/null; then
        return 1
    fi

    if ! printf 'GET /ready HTTP/1.0\r\nHost: 127.0.0.1\r\n\r\n' >&3 2>/dev/null; then
        exec 3<&-
        exec 3>&-
        return 1
    fi

    while IFS= read -r -t 2 -u 3 line || [[ -n "${line}" ]]; do
        response="${response}${line}"$'\n'
        if [[ "${response}" == *'"success":true'* ]]; then
            break
        fi
        line=""
    done

    exec 3<&-
    exec 3>&-

    [[ "${response}" == *'"success":true'* ]]
}

test_version() {
    local output rc

    if [[ ! -x "${RSPAMADM_BIN}" ]]; then
        printf 'FAIL: binary not found: %s\n' "${RSPAMADM_BIN}" >&2
        return 1
    fi

    if output="$("${RSPAMADM_BIN}" -V 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: rspamadm -V exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "Rspamadm ${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<Rspamadm %s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: rspamadm reports exact version %s\n' "${EXPECTED_VERSION}"
}

test_runtime_identity_and_data_dir() {
    local current_user marker actual

    current_user="$(id -un 2>/dev/null)"
    if [[ "${current_user}" != "${EXPECTED_USER}" ]]; then
        printf 'FAIL: expected runtime user %s, got %s\n' \
            "${EXPECTED_USER}" "${current_user}" >&2
        return 1
    fi

    if [[ ! -d "${DATA_DIR}" || ! -w "${DATA_DIR}" ]]; then
        printf 'FAIL: data directory %s is missing or not writable\n' \
            "${DATA_DIR}" >&2
        return 1
    fi

    if ! DATA_PROBE="$(mktemp "${DATA_DIR}/.kunpengtest.XXXXXX")"; then
        printf 'FAIL: could not create a temporary file in %s\n' \
            "${DATA_DIR}" >&2
        return 1
    fi

    marker="rspamd-data-${EXPECTED_VERSION}"
    if ! printf '%s\n' "${marker}" > "${DATA_PROBE}"; then
        printf 'FAIL: could not write to %s\n' "${DATA_PROBE}" >&2
        return 1
    fi

    if ! actual="$(cat "${DATA_PROBE}")"; then
        printf 'FAIL: could not read back %s\n' "${DATA_PROBE}" >&2
        return 1
    fi

    if [[ "${actual}" != "${marker}" ]]; then
        printf 'FAIL: data dir read-back mismatch: expected=<%s> actual=<%s>\n' \
            "${marker}" "${actual}" >&2
        return 1
    fi

    rm -f "${DATA_PROBE}"
    DATA_PROBE=""

    printf 'PASS: runs as %s and %s supports write/read\n' \
        "${current_user}" "${DATA_DIR}"
}

test_service_scan() {
    local log_file mail_file scan_output rc ready attempt
    local action_re score_re required_re symbols_re skipped_re

    WORK_DIR="$(mktemp -d)" || {
        printf 'FAIL: could not create temporary work directory\n' >&2
        return 1
    }
    log_file="${WORK_DIR}/rspamd.log"
    mail_file="${WORK_DIR}/message.eml"

    printf '%s\n' \
        'From: Sender <sender@example.com>' \
        'To: Recipient <recipient@example.com>' \
        'Date: Mon, 01 Jan 2024 00:00:00 +0000' \
        'Message-ID: <kunpengtest-rspamd@example.com>' \
        'Subject: rspamd functional test' \
        'MIME-Version: 1.0' \
        'Content-Type: text/plain; charset=utf-8' \
        '' \
        'Hello from the rspamd functional test.' > "${mail_file}"

    if [[ ! -x "${RSPAMD_BIN}" ]]; then
        printf 'FAIL: binary not found: %s\n' "${RSPAMD_BIN}" >&2
        return 1
    fi

    "${RSPAMD_BIN}" -f > "${log_file}" 2>&1 &
    SERVER_PID=$!

    ready=0
    for ((attempt = 0; attempt < 40; attempt++)); do
        if ! kill -0 "${SERVER_PID}" 2>/dev/null; then
            printf 'FAIL: rspamd exited before becoming ready\n' >&2
            printf 'server log tail:\n%s\n' \
                "$(tail -n 30 "${log_file}" 2>/dev/null)" >&2
            return 1
        fi
        if probe_ready; then
            ready=1
            break
        fi
        sleep 0.5
    done

    if [[ "${ready}" -ne 1 ]]; then
        printf 'FAIL: controller /ready did not report success within bounded wait\n' >&2
        printf 'server log tail:\n%s\n' \
            "$(tail -n 30 "${log_file}" 2>/dev/null)" >&2
        return 1
    fi

    if scan_output="$("${RSPAMC_BIN}" -h "${NORMAL_ADDR}" -t 15 -j symbols "${mail_file}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: rspamc scan exited %s: %s\n' "${rc}" "${scan_output}" >&2
        printf 'server log tail:\n%s\n' \
            "$(tail -n 30 "${log_file}" 2>/dev/null)" >&2
        return 1
    fi

    action_re='"action"[[:space:]]*:[[:space:]]*"(no action|greylist|add header|rewrite subject|soft reject|reject)"'
    score_re='"score"[[:space:]]*:[[:space:]]*-?[0-9]+(\.[0-9]+)?'
    required_re='"required_score"[[:space:]]*:[[:space:]]*-?[0-9]+(\.[0-9]+)?'
    symbols_re='"symbols"[[:space:]]*:[[:space:]]*\{'
    skipped_re='"is_skipped"[[:space:]]*:[[:space:]]*false'

    if [[ ! "${scan_output}" =~ ${action_re} ]]; then
        printf 'FAIL: scan response has no valid action: %s\n' "${scan_output}" >&2
        return 1
    fi

    if [[ ! "${scan_output}" =~ ${score_re} || ! "${scan_output}" =~ ${required_re} ]]; then
        printf 'FAIL: scan response has no numeric score/required_score: %s\n' \
            "${scan_output}" >&2
        return 1
    fi

    if [[ ! "${scan_output}" =~ ${symbols_re} ]]; then
        printf 'FAIL: scan response has no symbols object: %s\n' "${scan_output}" >&2
        return 1
    fi

    if [[ ! "${scan_output}" =~ ${skipped_re} ]]; then
        printf 'FAIL: scan was skipped or is_skipped missing: %s\n' \
            "${scan_output}" >&2
        return 1
    fi

    printf 'PASS: normal worker scanned message and returned action/score/symbols JSON\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_runtime_identity_and_data_dir; then
        failures=$((failures + 1))
    fi
    if ! test_service_scan; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
