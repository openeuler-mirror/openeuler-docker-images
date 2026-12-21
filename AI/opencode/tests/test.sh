#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WORK_DIR=""
SERVER_PID=""

cleanup() {
    stop_server
    if [ -n "${WORK_DIR}" ] && [ -d "${WORK_DIR}" ]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

stop_server() {
    local i
    if [ -n "${SERVER_PID}" ] && kill -0 "${SERVER_PID}" 2>/dev/null; then
        kill "${SERVER_PID}" 2>/dev/null
        for i in 1 2 3 4 5; do
            kill -0 "${SERVER_PID}" 2>/dev/null || break
            sleep 1
        done
        if kill -0 "${SERVER_PID}" 2>/dev/null; then
            kill -9 "${SERVER_PID}" 2>/dev/null
        fi
        wait "${SERVER_PID}" 2>/dev/null
    fi
    SERVER_PID=""
}

run_opencode() {
    exec env \
        HOME="${WORK_DIR}/home" \
        OPENCODE_TEST_HOME="${WORK_DIR}/home" \
        TMPDIR="${WORK_DIR}/tmp" \
        XDG_DATA_HOME="${WORK_DIR}/xdg-data" \
        XDG_CONFIG_HOME="${WORK_DIR}/xdg-config" \
        XDG_CACHE_HOME="${WORK_DIR}/xdg-cache" \
        XDG_STATE_HOME="${WORK_DIR}/xdg-state" \
        OPENCODE_DISABLE_MODELS_FETCH=1 \
        OPENCODE_DISABLE_AUTOUPDATE=1 \
        OPENCODE_DISABLE_PROJECT_CONFIG=1 \
        NO_COLOR=1 \
        opencode "$@"
}

test_version() {
    local out line

    if ! out="$(run_opencode --version 2>&1)"; then
        printf 'FAIL: opencode --version exited non-zero: %s\n' "${out:0:200}" >&2
        return 1
    fi

    line="${out%%$'\n'*}"
    line="${line%$'\r'}"
    line="${line#opencode }"
    line="${line#v}"
    if [[ "${line}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${line:0:200}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${line}"
    return 0
}

test_debug_paths() {
    local out line data_line rest expected

    expected="${WORK_DIR}/xdg-data/opencode"
    if ! out="$(run_opencode debug paths 2>&1)"; then
        printf 'FAIL: opencode debug paths exited non-zero: %s\n' "${out:0:200}" >&2
        return 1
    fi

    data_line=""
    while IFS= read -r line; do
        case "${line}" in
            data[[:space:]]*)
                data_line="${line}"
                break
                ;;
        esac
    done <<< "${out}"

    if [[ -z "${data_line}" ]]; then
        printf 'FAIL: debug paths output has no data entry: %s\n' "${out:0:200}" >&2
        return 1
    fi

    rest="${data_line#data}"
    while [[ "${rest}" == " "* ]]; do
        rest="${rest# }"
    done
    rest="${rest%$'\r'}"

    if [[ "${rest}" != "${expected}" ]]; then
        printf 'FAIL: debug paths data expected <%s>, got <%s>\n' \
            "${expected}" "${rest:0:200}" >&2
        return 1
    fi
    if [[ ! -d "${expected}" ]]; then
        printf 'FAIL: debug paths data directory does not exist: %s\n' "${expected}" >&2
        return 1
    fi

    printf 'PASS: debug paths data directory: %s\n' "${rest}"
    return 0
}

test_serve_session() {
    local workspace="${WORK_DIR}/workspace"
    local server_log="${WORK_DIR}/server.log"
    local title_re id_re
    local line url create_raw create_code create_body
    local list_out session_id="" i

    title_re='"title"[[:space:]]*:[[:space:]]*"kunpeng-test-session"'

    (
        cd "${workspace}" || exit 1
        OPENCODE_SERVER_PASSWORD="opencode-test-password" run_opencode serve --hostname 127.0.0.1 --port 0
    ) >"${server_log}" 2>&1 &
    SERVER_PID=$!

    url=""
    for ((i = 0; i < 30; i++)); do
        if grep -q 'server listening on http://127.0.0.1:' "${server_log}" 2>/dev/null; then
            url="$(grep -m1 -o 'http://127.0.0.1:[0-9]*' "${server_log}")"
            break
        fi
        if ! kill -0 "${SERVER_PID}" 2>/dev/null; then
            break
        fi
        sleep 1
    done

    if [[ -z "${url}" ]]; then
        line="$(<"${server_log}")"
        line="${line//$'\n'/ }"
        printf 'FAIL: opencode serve did not report a loopback URL within 30s: %s\n' \
            "${line:0:300}" >&2
        return 1
    fi

    if ! create_raw="$(
        curl -sS --max-time 10 \
            -u 'opencode:opencode-test-password' \
            -H 'Content-Type: application/json' \
            -X POST --data '{"title":"kunpeng-test-session"}' \
            -w $'\n%{http_code}' "${url}/api/session" 2>&1
    )"; then
        printf 'FAIL: POST /session request failed: %s\n' "${create_raw:0:200}" >&2
        return 1
    fi
    create_code="${create_raw##*$'\n'}"
    create_body="${create_raw%$'\n'*}"

    if [[ "${create_code}" != "200" ]]; then
        printf 'FAIL: POST /session returned HTTP %s: %s\n' \
            "${create_code}" "${create_body:0:200}" >&2
        return 1
    fi
    if [[ ! "${create_body}" =~ ${title_re} ]]; then
        printf 'FAIL: POST /session response missing title: %s\n' "${create_body:0:200}" >&2
        return 1
    fi
    if [[ "${create_body}" =~ \"id\"[[:space:]]*:[[:space:]]*\"([^\"]+)\" ]]; then
        session_id="${BASH_REMATCH[1]}"
    fi
    if [[ -z "${session_id}" ]]; then
        printf 'FAIL: POST /session response missing id: %s\n' "${create_body:0:200}" >&2
        return 1
    fi
    id_re='"id"[[:space:]]*:[[:space:]]*"'"${session_id}"'"'

    stop_server

    if ! list_out="$(
        cd "${workspace}" || exit 1
        run_opencode session list --format json 2>&1
    )"; then
        printf 'FAIL: opencode session list exited non-zero: %s\n' \
            "${list_out:0:200}" >&2
        return 1
    fi
    if [[ ! "${list_out}" =~ ${id_re} || ! "${list_out}" =~ ${title_re} ]]; then
        printf 'FAIL: session list did not return persisted session: %s\n' \
            "${list_out:0:200}" >&2
        return 1
    fi

    printf 'PASS: serve session create persisted and CLI readback %s\n' "${session_id}"
    return 0
}

main() {
    local failures=0

    if ! WORK_DIR="$(mktemp -d)"; then
        printf 'FATAL: failed to create temporary directory\n' >&2
        return 1
    fi
    mkdir -p "${WORK_DIR}/home" "${WORK_DIR}/tmp" \
        "${WORK_DIR}/xdg-data" "${WORK_DIR}/xdg-config" \
        "${WORK_DIR}/xdg-cache" "${WORK_DIR}/xdg-state" \
        "${WORK_DIR}/workspace"

    test_version || failures=$((failures + 1))
    test_debug_paths || failures=$((failures + 1))
    test_serve_session || failures=$((failures + 1))

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
    return 0
}

main "$@"
