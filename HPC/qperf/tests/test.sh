#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="qperf"
LISTEN_PORT="19765"
SERVER_PID=""
SERVER_LOG=""
CONF_OUTPUT=""

cleanup() {
    if [[ -n "${SERVER_PID}" ]] && kill -0 "${SERVER_PID}" 2>/dev/null; then
        kill "${SERVER_PID}" 2>/dev/null || true
        wait "${SERVER_PID}" 2>/dev/null || true
    fi
    if [[ -n "${SERVER_LOG}" ]]; then
        rm -f "${SERVER_LOG}"
    fi
}
trap cleanup EXIT

dump_server_log() {
    if [[ -n "${SERVER_LOG}" && -f "${SERVER_LOG}" ]]; then
        printf 'qperf server log:\n' >&2
        while IFS= read -r line; do
            printf '  %s\n' "${line}" >&2
        done < "${SERVER_LOG}"
    fi
}

test_version() {
    local output rc

    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found in PATH: %s\n' "${BINARY}" >&2
        return 1
    fi

    if output="$("${BINARY}" --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: %s --version exited %s: %s\n' \
            "${BINARY}" "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "qperf ${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<qperf %s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${output}"
}

start_server() {
    SERVER_LOG="/tmp/qperf-server-$$.log"
    "${BINARY}" --listen_port "${LISTEN_PORT}" >"${SERVER_LOG}" 2>&1 &
    SERVER_PID=$!
}

wait_for_server() {
    local attempt output

    for attempt in 1 2 3 4 5 6 7 8 9 10; do
        if ! kill -0 "${SERVER_PID}" 2>/dev/null; then
            printf 'FAIL: qperf server exited before becoming ready\n' >&2
            dump_server_log
            return 1
        fi
        if output="$("${BINARY}" --wait_server 1 --listen_port "${LISTEN_PORT}" \
                --host 127.0.0.1 conf 2>&1)"; then
            CONF_OUTPUT="${output}"
            printf 'PASS: qperf server ready on port %s (attempt %s)\n' \
                "${LISTEN_PORT}" "${attempt}"
            return 0
        fi
        sleep 1
    done

    printf 'FAIL: qperf server did not become ready on port %s\n' \
        "${LISTEN_PORT}" >&2
    dump_server_log
    return 1
}

test_conf() {
    local output="${CONF_OUTPUT}" line loc_qperf="" rem_qperf=""

    if [[ -z "${output}" ]]; then
        printf 'FAIL: conf produced no output\n' >&2
        return 1
    fi

    while IFS= read -r line; do
        if [[ "${line}" =~ ^[[:space:]]*loc_qperf[[:space:]]*=[[:space:]]*([^[:space:]]+)[[:space:]]*$ ]]; then
            loc_qperf="${BASH_REMATCH[1]}"
        elif [[ "${line}" =~ ^[[:space:]]*rem_qperf[[:space:]]*=[[:space:]]*([^[:space:]]+)[[:space:]]*$ ]]; then
            rem_qperf="${BASH_REMATCH[1]}"
        fi
    done <<< "${output}"

    if [[ "${loc_qperf}" != "${EXPECTED_VERSION}" || "${rem_qperf}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: conf version mismatch: expected=<%s> loc_qperf=<%s> rem_qperf=<%s>\n' \
            "${EXPECTED_VERSION}" "${loc_qperf:-<missing>}" "${rem_qperf:-<missing>}" >&2
        printf 'conf output:\n%s\n' "${output}" >&2
        return 1
    fi

    printf 'PASS: conf roundtrip reports qperf %s on client and server\n' "${EXPECTED_VERSION}"
}

assert_measurement() {
    local output="$1" test_name="$2" metric="$3" unit_re="$4"
    local line header_seen=0 metric_seen=0 value=""

    while IFS= read -r line; do
        if [[ "${line}" == "${test_name}:" ]]; then
            header_seen=1
            continue
        fi
        if [[ "${line}" =~ ^[[:space:]]*${metric}[[:space:]]*=[[:space:]]*([0-9][0-9,.]*)[[:space:]]+(${unit_re})$ ]]; then
            metric_seen=1
            value="${BASH_REMATCH[1]}"
        fi
    done <<< "${output}"

    if (( header_seen == 0 )); then
        printf 'FAIL: %s output missing test header %s:\n%s\n' \
            "${test_name}" "${test_name}" "${output}" >&2
        return 1
    fi
    if (( metric_seen == 0 )); then
        printf 'FAIL: %s output missing metric %s with valid unit\n%s\n' \
            "${test_name}" "${metric}" "${output}" >&2
        return 1
    fi
    if [[ ! "${value}" =~ [1-9] ]]; then
        printf 'FAIL: %s reported zero %s value: <%s>\n' \
            "${test_name}" "${metric}" "${value}" >&2
        return 1
    fi
    return 0
}

test_tcp_lat() {
    local output rc

    if output="$("${BINARY}" --wait_server 5 --listen_port "${LISTEN_PORT}" \
            --time 1 --host 127.0.0.1 tcp_lat 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: tcp_lat exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    assert_measurement "${output}" "tcp_lat" "latency" "(ns|us|ms|sec)" || return 1
    printf 'PASS: tcp_lat returned a positive latency measurement\n'
}

test_tcp_bw() {
    local output rc

    if output="$("${BINARY}" --wait_server 5 --listen_port "${LISTEN_PORT}" \
            --time 1 --host 127.0.0.1 tcp_bw 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: tcp_bw exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    assert_measurement "${output}" "tcp_bw" "bw" "(bytes/sec|KB/sec|MB/sec|GB/sec|TB/sec)" || return 1
    printf 'PASS: tcp_bw returned a positive bandwidth measurement\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi

    if command -v "${BINARY}" >/dev/null 2>&1; then
        start_server
        if wait_for_server; then
            if ! test_conf; then
                failures=$((failures + 1))
            fi
            if ! test_tcp_lat; then
                failures=$((failures + 1))
            fi
            if ! test_tcp_bw; then
                failures=$((failures + 1))
            fi
        else
            failures=$((failures + 1))
        fi
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
