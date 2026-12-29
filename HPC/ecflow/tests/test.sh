#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WORK_DIR=""
PROBE_FILE=""
SERVER_PID=""
PORT=3141

cleanup() {
    if [[ -n "${SERVER_PID}" ]]; then
        if kill -0 "${SERVER_PID}" 2>/dev/null; then
            ecflow_client --terminate=yes --host=localhost --port="${PORT}" >/dev/null 2>&1 || true
            for _ in 1 2 3 4 5 6 7 8 9 10; do
                if ! kill -0 "${SERVER_PID}" 2>/dev/null; then
                    break
                fi
                if [[ "$(awk '{print $3}' "/proc/${SERVER_PID}/stat" 2>/dev/null)" == "Z" ]]; then
                    break
                fi
                sleep 1
            done
        fi
        if kill -0 "${SERVER_PID}" 2>/dev/null; then
            kill -9 "${SERVER_PID}" 2>/dev/null
        fi
        wait "${SERVER_PID}" 2>/dev/null
    fi
    if [[ -n "${PROBE_FILE}" && -e "${PROBE_FILE}" ]]; then
        rm -f "${PROBE_FILE}"
    fi
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local output actual

    if ! output="$(ecflow_server --version 2>&1)"; then
        printf 'FAIL: ecflow_server --version failed: %s\n' "${output}" >&2
        return 1
    fi

    if [[ "${output}" =~ version\(([^\)]+)\) ]]; then
        actual="${BASH_REMATCH[1]}"
    else
        printf 'FAIL: could not parse version from: %s\n' "${output}" >&2
        return 1
    fi

    if [[ "${actual}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${actual}" >&2
        return 1
    fi

    printf 'PASS: ecflow_server reports exact version %s\n' "${actual}"
}

test_python_api() {
    local output

    if ! output="$(python3 -c 'import ecflow; print(ecflow.__version__)' 2>&1)"; then
        printf 'FAIL: Python ecflow module import failed: %s\n' "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: Python module version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: Python ecflow module reports exact version %s\n' "${output}"
}

test_default_ecf_home() {
    local default_home="${ECF_HOME:-}" token actual

    if [[ -z "${default_home}" || ! -d "${default_home}" ]]; then
        printf 'FAIL: default ECF_HOME directory missing: <%s>\n' "${default_home}" >&2
        return 1
    fi

    if ! PROBE_FILE="$(mktemp "${default_home}/.ecflow-test.XXXXXX" 2>&1)"; then
        printf 'FAIL: default ECF_HOME not writable: %s: %s\n' \
            "${default_home}" "${PROBE_FILE}" >&2
        PROBE_FILE=""
        return 1
    fi

    token="ecflow-home-probe-$$"
    if ! printf '%s\n' "${token}" > "${PROBE_FILE}"; then
        printf 'FAIL: failed to write into default ECF_HOME: %s\n' "${PROBE_FILE}" >&2
        return 1
    fi

    actual="$(cat "${PROBE_FILE}")"
    if [[ "${actual}" != "${token}" ]]; then
        printf 'FAIL: read-back mismatch in default ECF_HOME: expected=<%s> actual=<%s>\n' \
            "${token}" "${actual}" >&2
        return 1
    fi

    rm -f "${PROBE_FILE}"
    PROBE_FILE=""

    printf 'PASS: default ECF_HOME %s is writable and supports write/read-back\n' "${default_home}"
}

test_server_data_path() {
    local i ready=0 output

    WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/ecflow-test.XXXXXX")"
    export ECF_HOME="${WORK_DIR}"
    export ECF_PORT="${PORT}"
    export LANG="${LANG:-C.utf8}"

    ecflow_server >"${WORK_DIR}/server.log" 2>&1 &
    SERVER_PID=$!

    for ((i = 0; i < 60; i++)); do
        if ecflow_client --ping --host=localhost --port="${PORT}" >/dev/null 2>&1; then
            ready=1
            break
        fi
        if ! kill -0 "${SERVER_PID}" 2>/dev/null; then
            printf 'FAIL: ecflow_server exited before becoming ready\n' >&2
            cat "${WORK_DIR}/server.log" >&2
            return 1
        fi
        sleep 1
    done

    if [[ "${ready}" -ne 1 ]]; then
        printf 'FAIL: ecflow_server did not respond to ecflow_client --ping\n' >&2
        cat "${WORK_DIR}/server.log" >&2
        return 1
    fi

    cat > "${WORK_DIR}/test.def" <<'DEF'
suite ecflow_test
  task t1
endsuite
DEF

    if ! output="$(ecflow_client --load="${WORK_DIR}/test.def" --host=localhost --port="${PORT}" 2>&1)"; then
        printf 'FAIL: ecflow_client --load failed: %s\n' "${output}" >&2
        return 1
    fi

    if ! output="$(ecflow_client --get --host=localhost --port="${PORT}" 2>&1)"; then
        printf 'FAIL: ecflow_client --get failed: %s\n' "${output}" >&2
        return 1
    fi

    if ! printf '%s\n' "${output}" | grep -Eq '^[[:space:]]*suite ecflow_test([[:space:]]|$)'; then
        printf 'FAIL: loaded suite ecflow_test missing from server definitions:\n%s\n' "${output}" >&2
        return 1
    fi

    if ! printf '%s\n' "${output}" | grep -Eq '^[[:space:]]*task t1([[:space:]]|$)'; then
        printf 'FAIL: loaded task t1 missing from server definitions:\n%s\n' "${output}" >&2
        return 1
    fi

    printf 'PASS: ecflow_server accepted loaded definitions and returned them via ecflow_client --get\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_python_api; then
        failures=$((failures + 1))
    fi
    if ! test_default_ecf_home; then
        failures=$((failures + 1))
    fi
    if ! test_server_data_path; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
