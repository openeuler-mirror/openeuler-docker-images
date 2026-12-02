#!/bin/bash
# KunpengTest functional test for Apache Traffic Server.
#
# CI executes this file inside the image under test with `--entrypoint bash` and
# the script directory mounted read-only at /tmp/eptest. Injected env vars:
#   EXPECTED_VERSION (image version dir name), DOCKER_NAMESPACE, DOCKER_PACKAGE,
#   DOCKER_TAG, DOCKER_IMAGE.
#
# traffic-server is a service (HTTP reverse/caching proxy). Because `--entrypoint
# bash` overrides the image CMD, the server is not started automatically, so this
# test starts traffic_server itself, polls a live admin/JSONRPC metric via
# traffic_ctl until the server is ready, then asserts the running server reports
# the exact build version. Version evidence is the real `traffic_server
# --version` output (level 1: exact comparison).

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

ATS_ROOT="/usr/local/trafficserver"
TRAFFIC_SERVER="${ATS_ROOT}/bin/traffic_server"
TRAFFIC_CTL="${ATS_ROOT}/bin/traffic_ctl"
VERSION_METRIC="proxy.process.version.server.short"

WORKDIR=""
SERVER_PID=""

cleanup() {
    if [ -n "${SERVER_PID}" ]; then
        kill "${SERVER_PID}" 2>/dev/null
    fi
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local out line version
    if [ ! -x "${TRAFFIC_SERVER}" ]; then
        printf 'FAIL: %s not found or not executable\n' "${TRAFFIC_SERVER}"
        return 1
    fi
    out="$("${TRAFFIC_SERVER}" --version 2>&1 || true)"
    line="$(printf '%s\n' "${out}" | grep -F ' - traffic_server - ' | head -n1)"
    if [ -z "${line}" ]; then
        printf 'FAIL: cannot parse version line from traffic_server --version output: %s\n' \
            "$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-200)"
        return 1
    fi
    version="${line#* - traffic_server - }"
    version="${version%% - *}"
    if [ "${version}" = "${EXPECTED_VERSION}" ]; then
        printf 'PASS: traffic_server reports exact version %s\n' "${version}"
        return 0
    fi
    printf 'FAIL: expected version %s, traffic_server reported %s\n' "${EXPECTED_VERSION}" "${version}"
    return 1
}

test_server() {
    local out value ready=0 i=0
    if [ ! -x "${TRAFFIC_SERVER}" ] || [ ! -x "${TRAFFIC_CTL}" ]; then
        printf 'FAIL: traffic_server or traffic_ctl missing under %s/bin\n' "${ATS_ROOT}"
        return 1
    fi

    WORKDIR="$(mktemp -d)"
    nohup "${TRAFFIC_SERVER}" >"${WORKDIR}/traffic_server.log" 2>&1 &
    SERVER_PID=$!

    while [ "${i}" -lt 30 ]; do
        if out="$("${TRAFFIC_CTL}" metric get "${VERSION_METRIC}" 2>/dev/null)" && [ -n "${out}" ]; then
            ready=1
            break
        fi
        i=$((i + 1))
        sleep 1
    done

    if [ "${ready}" -ne 1 ]; then
        kill "${SERVER_PID}" 2>/dev/null
        SERVER_PID=""
        printf 'FAIL: traffic_server did not expose %s within 30s\n' "${VERSION_METRIC}"
        return 1
    fi

    value="${out#* }"
    if [ "${value}" = "${EXPECTED_VERSION}" ]; then
        printf 'PASS: running traffic_server reports metric %s = %s\n' "${VERSION_METRIC}" "${value}"
        return 0
    fi
    printf 'FAIL: expected running metric %s = %s, got %s\n' "${VERSION_METRIC}" "${EXPECTED_VERSION}" "${value}"
    return 1
}

main() {
    local failures=0
    test_version || failures=$((failures + 1))
    test_server  || failures=$((failures + 1))
    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"