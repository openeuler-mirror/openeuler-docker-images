#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="opencode"
WORK_DIR=""
SERVER_PID=""

cleanup() {
    if [[ -n "${SERVER_PID}" ]]; then
        kill "${SERVER_PID}" 2>/dev/null
        for _ in 1 2 3 4 5; do
            kill -0 "${SERVER_PID}" 2>/dev/null || break
            sleep 0.2
        done
        kill -9 "${SERVER_PID}" 2>/dev/null
        wait "${SERVER_PID}" 2>/dev/null
    fi
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local output rc

    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${BINARY}" >&2
        return 1
    fi

    if output="$("${BINARY}" --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: version command exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    actual="${output##* }"
    actual="${actual#v}"
    if [[ "${actual}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: opencode --version reports exact version %s\n' "${output}"
    return 0
}

test_server_session_api() {
    local pw url code title sid log_file home_dir project_dir i
    local create_json get_json gone_json delete_json list_json

    pw="kunpengtest-pass-$$"
    WORK_DIR="$(mktemp -d)" || {
        printf 'FAIL: could not create a temporary directory\n' >&2
        return 1
    }
    home_dir="${WORK_DIR}/home"
    project_dir="${WORK_DIR}/project"
    log_file="${WORK_DIR}/serve.log"
    list_json="${WORK_DIR}/list.json"
    create_json="${WORK_DIR}/create.json"
    get_json="${WORK_DIR}/get.json"
    delete_json="${WORK_DIR}/delete.json"
    gone_json="${WORK_DIR}/gone.json"

    if ! mkdir -p \
        "${home_dir}/.config" \
        "${home_dir}/.local/share" \
        "${home_dir}/.local/state" \
        "${home_dir}/.cache" \
        "${project_dir}"; then
        printf 'FAIL: could not create test working directories\n' >&2
        return 1
    fi

    (
        cd "${project_dir}" || exit 1
        HOME="${home_dir}" \
        XDG_CONFIG_HOME="${home_dir}/.config" \
        XDG_DATA_HOME="${home_dir}/.local/share" \
        XDG_CACHE_HOME="${home_dir}/.cache" \
        XDG_STATE_HOME="${home_dir}/.local/state" \
        OPENCODE_SERVER_PASSWORD="${pw}" \
        exec "${BINARY}" serve
    ) >"${log_file}" 2>&1 &
    SERVER_PID=$!

    url=""
    code=""
    for (( i = 0; i < 60; i++ )); do
        if ! kill -0 "${SERVER_PID}" 2>/dev/null; then
            printf 'FAIL: opencode serve exited before becoming ready\n' >&2
            sed -n '1,80p' "${log_file}" >&2
            return 1
        fi
        url="$(sed -n 's/^.*server listening on \(http:\/\/[^[:space:]]*\)$/\1/p' "${log_file}" | head -n 1)"
        if [[ -n "${url}" ]]; then
            if code="$(curl -sS -m 3 -u "opencode:${pw}" -o "${list_json}" -w '%{http_code}' "${url}/api/session" 2>/dev/null)"; then
                :
            else
                code="000"
            fi
            if [[ "${code}" == "200" ]]; then
                break
            fi
        fi
        sleep 0.5
    done

    if [[ -z "${url}" ]]; then
        printf 'FAIL: opencode serve did not log a listening URL within 30s\n' >&2
        sed -n '1,80p' "${log_file}" >&2
        return 1
    fi
    if [[ "${code}" != "200" ]]; then
        printf 'FAIL: opencode serve did not answer GET /session with HTTP 200 (last code=%s)\n' \
            "${code:-none}" >&2
        sed -n '1,80p' "${log_file}" >&2
        return 1
    fi

    title="kunpengtest-$$"
    if code="$(curl -sS -m 5 -u "opencode:${pw}" \
        -H 'Content-Type: application/json' \
        -d "{\"title\":\"${title}\"}" \
        -o "${create_json}" -w '%{http_code}' \
        "${url}/api/session" 2>/dev/null)"; then
        :
    else
        code="000"
    fi
    if [[ "${code}" != "200" ]]; then
        printf 'FAIL: session create returned HTTP %s instead of 200\n' "${code:-none}" >&2
        return 1
    fi
    if ! grep -Fq "\"title\":\"${title}\"" "${create_json}"; then
        printf 'FAIL: session create response did not contain requested title %s\n' "${title}" >&2
        return 1
    fi
    sid="$(sed -n 's/.*"id":"\([^"]*\)".*/\1/p' "${create_json}" | head -n 1)"
    if [[ -z "${sid}" ]]; then
        printf 'FAIL: session create response did not contain a session id\n' >&2
        return 1
    fi

    if code="$(curl -sS -m 5 -u "opencode:${pw}" \
        -o "${get_json}" -w '%{http_code}' \
        "${url}/api/session/${sid}" 2>/dev/null)"; then
        :
    else
        code="000"
    fi
    if [[ "${code}" != "200" ]]; then
        printf 'FAIL: session get returned HTTP %s instead of 200\n' "${code:-none}" >&2
        return 1
    fi
    if ! grep -Fq "\"id\":\"${sid}\"" "${get_json}" || \
       ! grep -Fq "\"title\":\"${title}\"" "${get_json}"; then
        printf 'FAIL: session get did not return the stored session id and title\n' >&2
        return 1
    fi

    if code="$(curl -sS -m 5 -X DELETE -u "opencode:${pw}" \
        -o "${delete_json}" -w '%{http_code}' \
        "${url}/api/session/${sid}" 2>/dev/null)"; then
        :
    else
        code="000"
    fi
    if [[ "${code}" != "204" && "${code}" != "200" ]]; then
        printf 'FAIL: session delete returned HTTP %s instead of 204\n' "${code:-none}" >&2
        return 1
    fi

    if code="$(curl -sS -m 5 -u "opencode:${pw}" \
        -o "${gone_json}" -w '%{http_code}' \
        "${url}/api/session/${sid}" 2>/dev/null)"; then
        :
    else
        code="000"
    fi
    if [[ "${code}" != "404" ]]; then
        printf 'FAIL: deleted session is still retrievable (HTTP %s instead of 404)\n' \
            "${code:-none}" >&2
        return 1
    fi

    printf 'PASS: opencode serve authenticated session list/create/get/delete roundtrip\n'
    return 0
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_server_session_api; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
    return 0
}

main "$@"
