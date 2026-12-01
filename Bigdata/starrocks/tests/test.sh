#!/bin/bash
# KunpengTest functional test for starrocks.
#
# CI executes this file inside the image under test with --entrypoint bash and
# the script directory mounted read-only at /tmp/eptest. The image entrypoint
# (/entrypoint.sh -> /opt/starrocks/fe/bin/start_fe.sh --daemon) is therefore
# NOT run automatically, so the service case below starts FE itself and polls
# it until ready before asserting a real HTTP request/response.
#
# Injected env vars: EXPECTED_VERSION, DOCKER_NAMESPACE, DOCKER_PACKAGE,
# DOCKER_TAG, DOCKER_IMAGE.
#
# Version evidence: the release tarball ships the backend binary with the
# compiled-in STARROCKS_VERSION. `starrocks_be --version` prints the first line
# as "<version>-<commit-sha>" (see upstream be/src/common/util/debug_util.cpp
# get_build_version()). The token before the first '-' is compared exactly with
# EXPECTED_VERSION.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

STARROCKS_HOME="/opt/starrocks"
BE_BIN="${STARROCKS_HOME}/be/lib/starrocks_be"
FE_START="${STARROCKS_HOME}/fe/bin/start_fe.sh"
FE_PID_FILE="${STARROCKS_HOME}/fe/bin/fe.pid"
FE_HTTP_URL="http://127.0.0.1:8030/api/health"

stop_fe() {
    local pid
    pid="$(cat "${FE_PID_FILE}" 2>/dev/null || true)"
    if [ -n "${pid}" ]; then
        kill "${pid}" 2>/dev/null || true
    fi
}

cleanup() {
    stop_fe
}
trap cleanup EXIT

be_version() {
    LD_LIBRARY_PATH="${STARROCKS_HOME}/be/lib/jemalloc:${STARROCKS_HOME}/be/lib:${LD_LIBRARY_PATH}" \
        "${BE_BIN}" --version 2>&1
}

test_version() {
    local out line version
    if [ ! -x "${BE_BIN}" ]; then
        echo "FAIL: starrocks_be binary not found at ${BE_BIN}"
        return 1
    fi
    out="$(be_version || true)"
    line="$(printf '%s\n' "${out}" | grep -m1 -E '^[0-9]+(\.[0-9]+)+-' || true)"
    version="$(printf '%s\n' "${line}" | cut -d'-' -f1)"
    if [ "${version}" = "${EXPECTED_VERSION}" ]; then
        echo "PASS: starrocks_be reports version ${EXPECTED_VERSION}"
        return 0
    fi
    echo "FAIL: expected starrocks_be version ${EXPECTED_VERSION}, got '${version}' (output: $(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-200))"
    return 1
}

test_fe_service() {
    local out i
    if [ ! -x "${FE_START}" ]; then
        echo "FAIL: FE start script not found at ${FE_START}"
        return 1
    fi

    "${FE_START}" --daemon >/dev/null 2>&1 || true

    i=0
    while [ "${i}" -lt 60 ]; do
        out="$(wget -qO- --no-proxy --timeout=3 --tries=1 "${FE_HTTP_URL}" 2>/dev/null || true)"
        if printf '%s' "${out}" | grep -q '"status":"OK"'; then
            echo "PASS: FE HTTP health endpoint ready: $(printf '%s' "${out}" | cut -c1-200)"
            return 0
        fi
        i=$((i + 1))
        sleep 2
    done
    echo "FAIL: FE did not become ready within $((i * 2))s (last response: '$(printf '%s' "${out}" | cut -c1-200)')"
    return 1
}

main() {
    local failures=0
    test_version || failures=$((failures + 1))
    test_fe_service || failures=$((failures + 1))
    if [ "${failures}" -eq 0 ]; then
        echo "ALL_TESTS_PASSED"
        return 0
    fi
    echo "TESTS_FAILED: ${failures} failure(s)"
    return 1
}

main "$@"
