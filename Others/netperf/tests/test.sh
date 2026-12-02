#!/bin/bash
# KunpengTest functional test for netperf.
#
# CI runs this file inside the image under test with --entrypoint bash and the
# script directory mounted read-only at /tmp/eptest. Injected env vars:
# EXPECTED_VERSION, DOCKER_NAMESPACE, DOCKER_PACKAGE, DOCKER_TAG, DOCKER_IMAGE.
#
# netperf ships two binaries (compiled and installed from the upstream
# HewlettPackard/netperf source): "netperf" (client) and "netserver"
# (server). Both report their version via "-V". The functional case starts
# "netserver" in the foreground and runs a real TCP_RR request/response
# benchmark through it over the loopback interface.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

SERVER_PID=""

cleanup() {
    if [ -n "${SERVER_PID}" ]; then
        kill "${SERVER_PID}" 2>/dev/null || true
        wait "${SERVER_PID}" 2>/dev/null || true
    fi
}
trap cleanup EXIT

find_bin() {
    local name="$1" p
    if command -v "${name}" >/dev/null 2>&1; then
        command -v "${name}"
        return 0
    fi
    for p in /usr/local/bin /usr/bin /usr/local/sbin /usr/sbin; do
        if [ -x "${p}/${name}" ]; then
            printf '%s\n' "${p}/${name}"
            return 0
        fi
    done
    return 1
}

test_netperf_version() {
    local bin out
    bin="$(find_bin netperf 2>/dev/null || true)"
    if [ -z "${bin}" ]; then
        echo "FAIL: netperf binary not found in PATH"
        return 1
    fi
    out="$("${bin}" -V 2>&1)"
    if [ "${out}" = "Netperf version ${EXPECTED_VERSION}" ]; then
        echo "PASS: netperf reports exact version ${EXPECTED_VERSION}"
        return 0
    fi
    echo "FAIL: expected 'Netperf version ${EXPECTED_VERSION}', got '${out}'"
    return 1
}

test_netserver_version() {
    local bin out
    bin="$(find_bin netserver 2>/dev/null || true)"
    if [ -z "${bin}" ]; then
        echo "FAIL: netserver binary not found in PATH"
        return 1
    fi
    out="$("${bin}" -V 2>&1)"
    if [ "${out}" = "Netperf version ${EXPECTED_VERSION}" ]; then
        echo "PASS: netserver reports exact version ${EXPECTED_VERSION}"
        return 0
    fi
    echo "FAIL: expected 'Netperf version ${EXPECTED_VERSION}', got '${out}'"
    return 1
}

test_round_trip() {
    local netperf_bin netserver_bin port out rc i diag
    netperf_bin="$(find_bin netperf 2>/dev/null || true)"
    netserver_bin="$(find_bin netserver 2>/dev/null || true)"
    if [ -z "${netperf_bin}" ] || [ -z "${netserver_bin}" ]; then
        echo "FAIL: netperf or netserver binary not found"
        return 1
    fi

    port=$(( 20000 + RANDOM % 20000 ))

    "${netserver_bin}" -D -p "${port}" >/dev/null 2>&1 &
    SERVER_PID=$!

    i=0
    while [ "${i}" -lt 15 ]; do
        out="$("${netperf_bin}" -H 127.0.0.1 -p "${port}" -t TCP_RR -l 1 2>&1)"
        rc=$?
        if [ "${rc}" -eq 0 ] && [[ "${out}" =~ [0-9]+\.[0-9]+ ]]; then
            echo "PASS: netperf TCP_RR request/response via netserver on port ${port}"
            return 0
        fi
        i=$(( i + 1 ))
        sleep 1
    done

    diag="${out}"
    diag="${diag//$'\n'/ }"
    echo "FAIL: netperf TCP_RR round-trip did not succeed (rc=${rc}): ${diag:0:200}"
    return 1
}

main() {
    local failures=0
    test_netperf_version || failures=$(( failures + 1 ))
    test_netserver_version || failures=$(( failures + 1 ))
    test_round_trip || failures=$(( failures + 1 ))
    if [ "${failures}" -eq 0 ]; then
        echo "ALL_TESTS_PASSED"
        return 0
    fi
    echo "TESTS_FAILED: ${failures} failure(s)"
    return 1
}

main "$@"