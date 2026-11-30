#!/bin/bash
# KunpengTest: version-evidence=upstream
#
# DeathStarBench (hotelReservation) functional test.
#
# CI executes this file inside the image under test with --entrypoint bash and
# the script directory mounted read-only at /tmp/eptest. Injected env vars:
# EXPECTED_VERSION, DOCKER_NAMESPACE, DOCKER_PACKAGE, DOCKER_TAG, DOCKER_IMAGE.
#
# DeathStarBench ships stripped Go service binaries with no embedded semantic
# version and no --version flag, so the version is verified by the pipeline
# against the upstream git tag (socialNetwork-<version>); this file only runs
# real functional assertions.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

FRONTEND_BIN="/usr/local/bin/frontend"
SERVICE_BINS="attractions frontend geo profile rate recommendation reservation review search user"
WORKDIR=""
SERVER_PID=""

cleanup() {
    if [ -n "${SERVER_PID}" ]; then
        kill "${SERVER_PID}" 2>/dev/null
        wait "${SERVER_PID}" 2>/dev/null
    fi
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

test_service_binaries() {
    local name missing=""
    for name in ${SERVICE_BINS}; do
        if [ ! -x "/usr/local/bin/${name}" ]; then
            missing="${missing} ${name}"
        fi
    done
    if [ -n "${missing}" ]; then
        printf 'FAIL: missing service binaries:%s\n' "${missing}"
        return 1
    fi
    printf 'PASS: all hotelReservation service binaries present and executable\n'
}

test_frontend_serves() {
    local i status

    if ! command -v curl >/dev/null 2>&1; then
        printf 'FATAL: curl is not available for the HTTP probe\n'
        return 1
    fi
    if [ ! -x "${FRONTEND_BIN}" ]; then
        printf 'FAIL: frontend binary not executable at %s\n' "${FRONTEND_BIN}"
        return 1
    fi

    WORKDIR="$(mktemp -d)" || {
        printf 'FAIL: could not create a temporary directory\n'
        return 1
    }

    cat >"${WORKDIR}/config.json" <<'EOF'
{
  "consulAddress": "127.0.0.1:8500",
  "jaegerAddress": "127.0.0.1:6831",
  "FrontendPort": "5000",
  "KnativeDomainName": ""
}
EOF

    ( cd "${WORKDIR}" && exec "${FRONTEND_BIN}" ) >"${WORKDIR}/frontend.log" 2>&1 &
    SERVER_PID=$!

    status=""
    for (( i = 0; i < 30; i++ )); do
        status="$(curl -s -o "${WORKDIR}/index.html" -w '%{http_code}' http://127.0.0.1:5000/ 2>/dev/null)"
        if [ "${status}" = "200" ]; then
            break
        fi
        sleep 1
    done

    if [ "${status}" != "200" ]; then
        printf 'FAIL: frontend did not return HTTP 200 on 127.0.0.1:5000 within 30s (last status=%s)\n' "${status}"
        return 1
    fi

    if ! grep -q 'Go Microservices Example' "${WORKDIR}/index.html"; then
        printf 'FAIL: frontend did not serve the expected index page content\n'
        return 1
    fi

    printf 'PASS: frontend served the hotelReservation index page over HTTP\n'
}

main() {
    local failures=0
    test_service_binaries || failures=$((failures + 1))
    test_frontend_serves || failures=$((failures + 1))
    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"