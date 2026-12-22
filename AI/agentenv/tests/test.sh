#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

SERVER_BIN="/server"
UBLK_DAEMON="/usr/local/bin/uvm-ublk-daemon"
CONFIG_FILE="/workspace/config/default.toml"
OVERLAYBD_CONFIG="/etc/overlaybd/overlaybd.json"
AENV_HOME="${AENV_HOME_PATH:-/workspace/env}"
API_KEY_FILE="${AENV_HOME}/secrets/api-key"
DEPS_DIR="${AENV_HOME}/deps"

API_PORT="8000"
if [[ -n "${API_ADDR:-}" ]]; then
    API_PORT="${API_ADDR##*:}"
fi
BASE_URL="http://127.0.0.1:${API_PORT}"

SERVER_PID=""
TMP_DIR=""
API_KEY=""
HTTP_STATUS=""
HTTP_BODY=""
CREATED_VOLUME_ID=""

cleanup() {
    if [[ -n "${CREATED_VOLUME_ID}" && -n "${SERVER_PID}" ]] && kill -0 "${SERVER_PID}" 2>/dev/null; then
        if ! curl -sS --max-time 5 -X DELETE \
            -H "X-API-Key: ${API_KEY}" \
            -o /dev/null \
            "${BASE_URL}/volumes/${CREATED_VOLUME_ID}" 2>/dev/null; then
            :
        fi
    fi
    if [[ -n "${SERVER_PID}" ]]; then
        if kill -0 "${SERVER_PID}" 2>/dev/null; then
            if ! kill -TERM "${SERVER_PID}" 2>/dev/null; then
                :
            fi
            local i
            for ((i = 0; i < 50; i++)); do
                if ! kill -0 "${SERVER_PID}" 2>/dev/null; then
                    break
                fi
                sleep 0.1
            done
            if kill -0 "${SERVER_PID}" 2>/dev/null; then
                if ! kill -KILL "${SERVER_PID}" 2>/dev/null; then
                    :
                fi
            fi
        fi
        if ! wait "${SERVER_PID}" 2>/dev/null; then
            :
        fi
        SERVER_PID=""
    fi
    if [[ -n "${TMP_DIR}" && -d "${TMP_DIR}" ]]; then
        rm -rf "${TMP_DIR}"
    fi
}
trap cleanup EXIT

show_server_log() {
    if [[ -f "${TMP_DIR}/server.log" ]]; then
        printf '%s\n' '--- server log (tail) ---' >&2
        if ! tail -n 80 "${TMP_DIR}/server.log" >&2; then
            :
        fi
    fi
}

run_bounded() {
    local limit_secs="$1"
    local log_file="$2"
    shift 2
    "$@" >"${log_file}" 2>&1 &
    local pid=$!
    local deadline=$((SECONDS + limit_secs))
    local rc=0
    while kill -0 "${pid}" 2>/dev/null; do
        if (( SECONDS >= deadline )); then
            if ! kill -TERM "${pid}" 2>/dev/null; then
                :
            fi
            sleep 0.5
            if kill -0 "${pid}" 2>/dev/null; then
                if ! kill -KILL "${pid}" 2>/dev/null; then
                    :
                fi
            fi
            if ! wait "${pid}" 2>/dev/null; then
                :
            fi
            printf 'FAIL: command timed out after %ss: %s\n' "${limit_secs}" "$*" >&2
            return 124
        fi
        sleep 0.1
    done
    wait "${pid}" || rc=$?
    return "${rc}"
}

test_layout() {
    local path
    for path in "${SERVER_BIN}" "${UBLK_DAEMON}"; do
        if [[ ! -f "${path}" || ! -s "${path}" || ! -x "${path}" ]]; then
            printf 'FAIL: expected executable missing, empty, or not executable: %s\n' "${path}" >&2
            return 1
        fi
    done
    for path in "${CONFIG_FILE}" "${OVERLAYBD_CONFIG}"; do
        if [[ ! -s "${path}" ]]; then
            printf 'FAIL: expected configuration file missing or empty: %s\n' "${path}" >&2
            return 1
        fi
    done

    shopt -s nullglob
    local firecrackers=("${DEPS_DIR}"/firecracker/*/firecracker)
    local kernels=("${DEPS_DIR}"/kernel/*/vmlinux.bin)
    local tools_images=("${DEPS_DIR}"/tools/*/image.json)
    local regctls=("${DEPS_DIR}"/regctl/*/regctl)
    shopt -u nullglob

    if (( ${#firecrackers[@]} == 0 )) || [[ ! -s "${firecrackers[0]}" || ! -x "${firecrackers[0]}" ]]; then
        printf 'FAIL: provisioned firecracker binary missing under %s/firecracker\n' "${DEPS_DIR}" >&2
        return 1
    fi
    if (( ${#kernels[@]} == 0 )) || [[ ! -s "${kernels[0]}" ]]; then
        printf 'FAIL: provisioned kernel image missing under %s/kernel\n' "${DEPS_DIR}" >&2
        return 1
    fi
    if (( ${#tools_images[@]} == 0 )) || [[ ! -s "${tools_images[0]}" ]]; then
        printf 'FAIL: provisioned tools image metadata missing under %s/tools\n' "${DEPS_DIR}" >&2
        return 1
    fi
    local tools_dir
    tools_dir="$(dirname "${tools_images[0]}")"
    shopt -s nullglob
    local tools_commits=("${tools_dir}"/*.commit)
    shopt -u nullglob
    if (( ${#tools_commits[@]} == 0 )) || [[ ! -s "${tools_commits[0]}" ]]; then
        printf 'FAIL: provisioned tools layer commit missing under %s\n' "${tools_dir}" >&2
        return 1
    fi
    if (( ${#regctls[@]} == 0 )) || [[ ! -s "${regctls[0]}" || ! -x "${regctls[0]}" ]]; then
        printf 'FAIL: provisioned regctl binary missing under %s/regctl\n' "${DEPS_DIR}" >&2
        return 1
    fi
    for path in \
        "${DEPS_DIR}/overlaybd/bin/overlaybd-create" \
        "${DEPS_DIR}/overlaybd/bin/overlaybd-resize" \
        "${DEPS_DIR}/overlaybd/bin/overlaybd-commit" \
        "${DEPS_DIR}/overlaybd/bin/overlaybd-apply"; do
        if [[ ! -s "${path}" || ! -x "${path}" ]]; then
            printf 'FAIL: provisioned overlaybd tool missing or not executable: %s\n' "${path}" >&2
            return 1
        fi
    done

    printf 'PASS: image artifacts and provisioned dependencies present\n'
}

test_setup_only() {
    local log="${TMP_DIR}/setup-only.log"
    if ! run_bounded 120 "${log}" "${SERVER_BIN}" --setup-only; then
        printf 'FAIL: /server --setup-only failed: %s\n' "$(<"${log}")" >&2
        return 1
    fi
    printf 'PASS: /server --setup-only completed\n'
}

test_ublk_daemon() {
    local log="${TMP_DIR}/ublk-help.log"
    if ! run_bounded 15 "${log}" "${UBLK_DAEMON}" --help; then
        printf 'FAIL: uvm-ublk-daemon --help failed\n' >&2
        return 1
    fi
    local output
    output="$(<"${log}")"
    if [[ "${output}" != *"--socket-path"* || "${output}" != *"--global-config"* || "${output}" != *"--resize-global-config"* ]]; then
        printf 'FAIL: uvm-ublk-daemon --help output missing expected options: <%s>\n' "${output}" >&2
        return 1
    fi
    printf 'PASS: uvm-ublk-daemon responds to --help\n'
}

check_server_prerequisites() {
    local missing=0
    if [[ ! -c /dev/kvm || ! -r /dev/kvm || ! -w /dev/kvm ]]; then
        printf 'PREREQ: /dev/kvm character device is not present and accessible\n' >&2
        missing=1
    fi
    if [[ ! -d /sys/module/ublk_drv ]]; then
        printf 'PREREQ: ublk_drv kernel module is not loaded\n' >&2
        missing=1
    fi
    if [[ ! -c /dev/ublk-control || ! -r /dev/ublk-control || ! -w /dev/ublk-control ]]; then
        printf 'PREREQ: /dev/ublk-control character device is not present and accessible\n' >&2
        missing=1
    fi
    if [[ ! -r /proc/sys/net/ipv4/ip_forward ]]; then
        printf 'PREREQ: cannot read /proc/sys/net/ipv4/ip_forward\n' >&2
        missing=1
    elif [[ "$(< /proc/sys/net/ipv4/ip_forward)" != "1" ]]; then
        printf 'PREREQ: IPv4 forwarding is disabled\n' >&2
        missing=1
    fi
    if [[ -e /sys/module/kvm_pvm ]]; then
        printf 'PREREQ: kvm_pvm module is loaded while AENV_VIRTUALIZATION_MODE=%s\n' \
            "${AENV_VIRTUALIZATION_MODE:-kvm}" >&2
        missing=1
    fi
    local cap_hex="" key value
    while read -r key value; do
        if [[ "${key}" == "CapEff:" ]]; then
            cap_hex="${value}"
        fi
    done < /proc/self/status
    if [[ -z "${cap_hex}" ]]; then
        printf 'PREREQ: cannot read effective capabilities from /proc/self/status\n' >&2
        missing=1
    else
        local cap_val=$((16#${cap_hex}))
        if (( (cap_val & (1 << 12)) == 0 )); then
            printf 'PREREQ: CAP_NET_ADMIN is not in the effective capability set\n' >&2
            missing=1
        fi
        if (( (cap_val & (1 << 21)) == 0 )); then
            printf 'PREREQ: CAP_SYS_ADMIN is not in the effective capability set\n' >&2
            missing=1
        fi
    fi
    return "${missing}"
}

start_server() {
    if [[ ! -x "${SERVER_BIN}" ]]; then
        printf 'FAIL: server binary not found or not executable: %s\n' "${SERVER_BIN}" >&2
        return 1
    fi
    "${SERVER_BIN}" >>"${TMP_DIR}/server.log" 2>&1 &
    SERVER_PID=$!

    local i status
    for ((i = 0; i < 180; i++)); do
        if ! kill -0 "${SERVER_PID}" 2>/dev/null; then
            printf 'FAIL: server exited before becoming ready\n' >&2
            show_server_log
            return 1
        fi
        if status="$(curl -sS --max-time 2 -o /dev/null -w '%{http_code}' "${BASE_URL}/health" 2>/dev/null)"; then
            if [[ "${status}" == "204" ]]; then
                printf 'PASS: server ready on %s\n' "${BASE_URL}"
                return 0
            fi
        fi
        sleep 0.5
    done

    printf 'FAIL: server did not become ready at %s/health within 90s\n' "${BASE_URL}" >&2
    show_server_log
    return 1
}

http_request() {
    local method="$1"
    local path="$2"
    local body="${3:-}"
    local auth_mode="${4:-yes}"
    local -a args=(-sS --max-time 10 -X "${method}" -o "${TMP_DIR}/response.body" -w '%{http_code}')
    if [[ "${auth_mode}" == "yes" ]]; then
        args+=(-H "X-API-Key: ${API_KEY}")
    elif [[ "${auth_mode}" == "wrong" ]]; then
        args+=(-H "X-API-Key: ${API_KEY}x")
    fi
    if [[ -n "${body}" ]]; then
        args+=(-H 'Content-Type: application/json' --data "${body}")
    fi
    args+=("${BASE_URL}${path}")

    local status
    if ! status="$(curl "${args[@]}" 2>"${TMP_DIR}/curl.err")"; then
        printf 'FAIL: curl %s %s failed: %s\n' "${method}" "${path}" "$(<"${TMP_DIR}/curl.err")" >&2
        return 1
    fi
    HTTP_STATUS="${status}"
    HTTP_BODY="$(<"${TMP_DIR}/response.body")"
}

test_health() {
    if ! http_request GET /health "" no; then
        return 1
    fi
    if [[ "${HTTP_STATUS}" != "204" ]]; then
        printf 'FAIL: GET /health expected HTTP 204, got %s body=<%s>\n' "${HTTP_STATUS}" "${HTTP_BODY}" >&2
        return 1
    fi
    printf 'PASS: GET /health returned 204 without authentication\n'
}

load_api_key() {
    if [[ ! -s "${API_KEY_FILE}" ]]; then
        printf 'FAIL: managed API key not found at %s\n' "${API_KEY_FILE}" >&2
        return 1
    fi
    API_KEY="$(<"${API_KEY_FILE}")"
    if [[ -z "${API_KEY}" ]]; then
        printf 'FAIL: managed API key at %s is empty\n' "${API_KEY_FILE}" >&2
        return 1
    fi
    printf 'PASS: managed API key present at %s\n' "${API_KEY_FILE}"
}

test_auth_and_sandbox_list() {
    if ! load_api_key; then
        return 1
    fi

    if ! http_request GET /sandboxes "" no; then
        return 1
    fi
    if [[ "${HTTP_STATUS}" != "401" ]]; then
        printf 'FAIL: GET /sandboxes without API key expected HTTP 401, got %s\n' "${HTTP_STATUS}" >&2
        return 1
    fi

    if ! http_request GET /sandboxes "" wrong; then
        return 1
    fi
    if [[ "${HTTP_STATUS}" != "401" ]]; then
        printf 'FAIL: GET /sandboxes with wrong API key expected HTTP 401, got %s\n' "${HTTP_STATUS}" >&2
        return 1
    fi

    if ! http_request GET /sandboxes "" yes; then
        return 1
    fi
    if [[ "${HTTP_STATUS}" != "200" ]]; then
        printf 'FAIL: GET /sandboxes with valid API key expected HTTP 200, got %s body=<%s>\n' "${HTTP_STATUS}" "${HTTP_BODY}" >&2
        return 1
    fi
    if ! jq -e 'type == "array"' "${TMP_DIR}/response.body" >/dev/null; then
        printf 'FAIL: GET /sandboxes expected a JSON array, got <%s>\n' "${HTTP_BODY}" >&2
        return 1
    fi
    printf 'PASS: API key authentication and sandbox listing\n'
}

test_version() {
    if ! http_request GET /nodes "" yes; then
        return 1
    fi
    if [[ "${HTTP_STATUS}" != "200" ]]; then
        printf 'FAIL: GET /nodes expected HTTP 200, got %s body=<%s>\n' "${HTTP_STATUS}" "${HTTP_BODY}" >&2
        return 1
    fi

    local actual
    if ! actual="$(jq -r 'if (type == "array" and length >= 1) then (.[0].version // "") else "" end' "${TMP_DIR}/response.body")"; then
        printf 'FAIL: GET /nodes returned invalid JSON: <%s>\n' "${HTTP_BODY}" >&2
        return 1
    fi
    if [[ -z "${actual}" ]]; then
        printf 'FAIL: GET /nodes did not report a node version: <%s>\n' "${HTTP_BODY}" >&2
        return 1
    fi
    if [[ "${actual}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch from /nodes: expected=<%s> actual=<%s> body=<%s>\n' \
            "${EXPECTED_VERSION}" "${actual}" "${HTTP_BODY}" >&2
        return 1
    fi
    printf 'PASS: exact server version from /nodes: %s\n' "${actual}"
}

test_volume_crud() {
    local volume_name="smoke-$$"
    local payload
    payload="$(printf '{"name":"%s","sizeMB":16,"mode":"exclusive"}' "${volume_name}")"

    if ! http_request POST /volumes "${payload}" yes; then
        return 1
    fi
    if [[ "${HTTP_STATUS}" != "201" ]]; then
        printf 'FAIL: POST /volumes expected HTTP 201, got %s body=<%s>\n' "${HTTP_STATUS}" "${HTTP_BODY}" >&2
        return 1
    fi
    local volume_id
    if ! volume_id="$(jq -r '.volumeID // empty' "${TMP_DIR}/response.body")"; then
        printf 'FAIL: POST /volumes returned invalid JSON: <%s>\n' "${HTTP_BODY}" >&2
        return 1
    fi
    if [[ -z "${volume_id}" ]]; then
        printf 'FAIL: POST /volumes response has no volumeID: <%s>\n' "${HTTP_BODY}" >&2
        return 1
    fi
    CREATED_VOLUME_ID="${volume_id}"
    if ! jq -e --arg name "${volume_name}" \
        '.volumeID != "" and .name == $name' \
        "${TMP_DIR}/response.body" >/dev/null; then
        printf 'FAIL: POST /volumes returned unexpected volume identity: <%s>\n' "${HTTP_BODY}" >&2
        return 1
    fi

    if ! http_request GET /volumes "" no; then
        return 1
    fi
    if [[ "${HTTP_STATUS}" != "401" ]]; then
        printf 'FAIL: GET /volumes without API key expected HTTP 401, got %s\n' "${HTTP_STATUS}" >&2
        return 1
    fi

    local attempt status_value=""
    for ((attempt = 0; attempt < 120; attempt++)); do
        if ! http_request GET "/volumes/${volume_id}" "" yes; then
            return 1
        fi
        if [[ "${HTTP_STATUS}" != "200" ]]; then
            printf 'FAIL: GET /volumes/%s expected HTTP 200, got %s body=<%s>\n' \
                "${volume_id}" "${HTTP_STATUS}" "${HTTP_BODY}" >&2
            return 1
        fi
        status_value="$(jq -r '.status // empty' "${TMP_DIR}/response.body")"
        if [[ "${status_value}" == "ready" ]]; then
            break
        fi
        sleep 0.5
    done
    if [[ "${status_value}" != "ready" ]]; then
        printf 'FAIL: volume %s did not reach ready status within 60s: <%s>\n' \
            "${volume_id}" "${HTTP_BODY}" >&2
        return 1
    fi
    if ! jq -e --arg id "${volume_id}" --arg name "${volume_name}" \
        '.volumeID == $id and .name == $name and .status == "ready"' \
        "${TMP_DIR}/response.body" >/dev/null; then
        printf 'FAIL: GET /volumes/%s returned unexpected volume: <%s>\n' \
            "${volume_id}" "${HTTP_BODY}" >&2
        return 1
    fi

    if ! http_request GET /volumes "" yes; then
        return 1
    fi
    if [[ "${HTTP_STATUS}" != "200" ]]; then
        printf 'FAIL: GET /volumes expected HTTP 200, got %s body=<%s>\n' "${HTTP_STATUS}" "${HTTP_BODY}" >&2
        return 1
    fi
    if ! jq -e --arg id "${volume_id}" 'type == "array" and any(.[]; .volumeID == $id)' \
        "${TMP_DIR}/response.body" >/dev/null; then
        printf 'FAIL: GET /volumes does not contain created volume %s: <%s>\n' "${volume_id}" "${HTTP_BODY}" >&2
        return 1
    fi

    if ! http_request GET /volumes/vol_missing_volume "" yes; then
        return 1
    fi
    if [[ "${HTTP_STATUS}" != "404" ]]; then
        printf 'FAIL: GET missing volume expected HTTP 404, got %s body=<%s>\n' "${HTTP_STATUS}" "${HTTP_BODY}" >&2
        return 1
    fi
    if ! http_request DELETE /volumes/vol_missing_volume "" yes; then
        return 1
    fi
    if [[ "${HTTP_STATUS}" != "404" ]]; then
        printf 'FAIL: DELETE missing volume expected HTTP 404, got %s body=<%s>\n' "${HTTP_STATUS}" "${HTTP_BODY}" >&2
        return 1
    fi

    if ! http_request DELETE "/volumes/${volume_id}" "" yes; then
        return 1
    fi
    if [[ "${HTTP_STATUS}" != "204" ]]; then
        printf 'FAIL: DELETE /volumes/%s expected HTTP 204, got %s body=<%s>\n' \
            "${volume_id}" "${HTTP_STATUS}" "${HTTP_BODY}" >&2
        return 1
    fi
    CREATED_VOLUME_ID=""

    if ! http_request GET "/volumes/${volume_id}" "" yes; then
        return 1
    fi
    if [[ "${HTTP_STATUS}" != "404" ]]; then
        printf 'FAIL: GET deleted volume expected HTTP 404, got %s body=<%s>\n' "${HTTP_STATUS}" "${HTTP_BODY}" >&2
        return 1
    fi

    if ! http_request GET /volumes "" yes; then
        return 1
    fi
    if [[ "${HTTP_STATUS}" != "200" ]]; then
        printf 'FAIL: GET /volumes after delete expected HTTP 200, got %s\n' "${HTTP_STATUS}" >&2
        return 1
    fi
    if ! jq -e --arg id "${volume_id}" 'type == "array" and all(.[]; .volumeID != $id)' \
        "${TMP_DIR}/response.body" >/dev/null; then
        printf 'FAIL: deleted volume %s still present in GET /volumes: <%s>\n' "${volume_id}" "${HTTP_BODY}" >&2
        return 1
    fi

    printf 'PASS: volume create/poll/list/get/delete and 401/404 paths\n'
}

main() {
    local failures=0
    TMP_DIR="$(mktemp -d)"

    if ! test_layout; then
        failures=$((failures + 1))
    fi
    if ! test_setup_only; then
        failures=$((failures + 1))
    fi
    if ! test_ublk_daemon; then
        failures=$((failures + 1))
    fi

    if check_server_prerequisites; then
        if ! start_server; then
            printf 'TESTS_FAILED: server failed to start\n' >&2
            return 1
        fi
        if ! test_health; then
            failures=$((failures + 1))
        fi
        if ! test_auth_and_sandbox_list; then
            failures=$((failures + 1))
        fi
        if ! test_version; then
            failures=$((failures + 1))
        fi
        if ! test_volume_crud; then
            failures=$((failures + 1))
        fi
    else
        printf 'SKIP: server API checks require host /dev/kvm, loaded ublk_drv with /dev/ublk-control, IPv4 forwarding, and CAP_NET_ADMIN/CAP_SYS_ADMIN\n' >&2
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
