#!/bin/bash
# KunpengTest functional test for canal deployer.
#
# CI runs this script inside the image under test with --entrypoint bash, the
# script directory mounted read-only at /tmp/eptest, and these env vars set:
#   EXPECTED_VERSION, DOCKER_NAMESPACE, DOCKER_PACKAGE, DOCKER_TAG, DOCKER_IMAGE.
#
# canal deployer is a long-running Java service. This test:
#   1. reads the release version from the canal.* jar artifact under
#      /opt/canal/lib (the Maven release artifact shipped by the official
#      canal.deployer-<version>.tar.gz) and compares it exactly to
#      EXPECTED_VERSION;
#   2. starts the service with the image entrypoint (/opt/canal/bin/startup.sh),
#      waits for the canal server port (TCP :11111) and the Prometheus metrics
#      endpoint (HTTP :11112), then asserts the metrics endpoint returns real
#      Prometheus exposition data (an HTTP request/response data path).

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

CANAL_BASE="/opt/canal"
STARTUP_PID=""
SERVER_PID=""

cleanup() {
    if [ -n "${SERVER_PID}" ]; then
        kill "${SERVER_PID}" 2>/dev/null
    fi
    if [ -n "${STARTUP_PID}" ]; then
        kill "${STARTUP_PID}" 2>/dev/null
    fi
}
trap cleanup EXIT

test_version() {
    local f v=""
    for f in "${CANAL_BASE}/lib/canal.deployer-"*.jar \
             "${CANAL_BASE}/lib/canal.server-"*.jar; do
        if [ -f "${f}" ]; then
            f="${f##*/}"
            f="${f%.jar}"
            v="${f##*-}"
            break
        fi
    done
    if [ -z "${v}" ]; then
        echo "FAIL: cannot read canal release version from ${CANAL_BASE}/lib"
        return 1
    fi
    if [ "${v}" = "${EXPECTED_VERSION}" ]; then
        echo "PASS: canal release version ${v} matches EXPECTED_VERSION"
        return 0
    fi
    echo "FAIL: expected canal version ${EXPECTED_VERSION}, got ${v}"
    return 1
}

test_service() {
    local i=0 metrics="" ready=0

    rm -f "${CANAL_BASE}/bin/canal.pid"
    bash "${CANAL_BASE}/bin/startup.sh" </dev/null >/dev/null 2>&1 &
    STARTUP_PID=$!

    while [ "${i}" -lt 40 ]; do
        if [ -z "${SERVER_PID}" ] && [ -f "${CANAL_BASE}/bin/canal.pid" ]; then
            SERVER_PID="$(cat "${CANAL_BASE}/bin/canal.pid" 2>/dev/null)"
        fi
        metrics="$(wget -q -T 5 -O - "http://127.0.0.1:11112/metrics" 2>/dev/null)"
        if [ -n "${metrics}" ]; then
            if (exec 3<>"/dev/tcp/127.0.0.1/11111") 2>/dev/null; then
                ready=1
                break
            fi
        fi
        i=$((i + 1))
        sleep 1
    done

    if [ "${ready}" -ne 1 ]; then
        echo "FAIL: canal did not become ready within ${i}s"
        return 1
    fi

    case "${metrics}" in
        *process_cpu_seconds_total*)
            echo "PASS: canal metrics HTTP endpoint returned Prometheus data"
            return 0
            ;;
    esac
    echo "FAIL: canal metrics endpoint returned unexpected data"
    return 1
}

main() {
    local failures=0
    test_version || failures=$((failures + 1))
    test_service || failures=$((failures + 1))
    if [ "${failures}" -eq 0 ]; then
        echo "ALL_TESTS_PASSED"
        return 0
    fi
    echo "TESTS_FAILED: ${failures} failure(s)"
    return 1
}

main "$@"