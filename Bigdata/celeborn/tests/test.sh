#!/bin/bash
# KunpengTest functional test for Apache Celeborn.
#
# CI executes this file inside the image under test with --entrypoint bash and
# the script directory mounted read-only at /tmp/eptest. Injected env vars:
# EXPECTED_VERSION (image version dir name), DOCKER_NAMESPACE, DOCKER_PACKAGE,
# DOCKER_TAG, DOCKER_IMAGE.
#
# The image ships the upstream binary distribution created by
# build/make-distribution.sh, whose RELEASE file records the Maven project
# version. The service test starts the master and a worker, then verifies the
# master REST API serves its configuration and reports the registered worker.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

CELEBORN_HOME="${CELEBORN_HOME:-/opt/celeborn}"
WORKDIR=""

cleanup() {
    local f pid
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        if [ -d "${WORKDIR}/pids" ]; then
            for f in "${WORKDIR}/pids"/*.pid; do
                [ -f "${f}" ] || continue
                pid="$(cat "${f}" 2>/dev/null || true)"
                [ -n "${pid}" ] && kill "${pid}" 2>/dev/null || true
            done
        fi
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local release_file version
    release_file="${CELEBORN_HOME}/RELEASE"
    if [ ! -r "${release_file}" ]; then
        echo "FAIL: distribution metadata ${release_file} is not readable"
        return 1
    fi
    # make-distribution.sh writes: "Celeborn <project.version> (git revision ...)"
    version="$(awk '/^Celeborn /{print $2; exit}' "${release_file}" 2>/dev/null || true)"
    if [ "${version}" = "${EXPECTED_VERSION}" ]; then
        echo "PASS: Celeborn distribution reports exact version ${EXPECTED_VERSION}"
        return 0
    fi
    echo "FAIL: expected Celeborn version ${EXPECTED_VERSION}, got '${version}'"
    return 1
}

test_service() {
    local conf_dir log_dir pid_dir http_code i workers
    WORKDIR="$(mktemp -d /tmp/celeborn-test.XXXXXX)"
    conf_dir="${WORKDIR}/conf"
    log_dir="${WORKDIR}/logs"
    pid_dir="${WORKDIR}/pids"
    mkdir -p "${conf_dir}" "${log_dir}" "${pid_dir}" "${WORKDIR}/storage" "${WORKDIR}/working"

    # The distribution tree is root-owned, so direct the runtime state to the
    # writable temp dir and bind the services to loopback for deterministic
    # in-container testing.
    cat > "${conf_dir}/celeborn-defaults.conf" <<EOF
celeborn.master.host = 127.0.0.1
celeborn.master.http.host = 127.0.0.1
celeborn.master.endpoints = 127.0.0.1:9097
celeborn.worker.storage.dirs = ${WORKDIR}/storage
celeborn.worker.storage.workingDir = ${WORKDIR}/working
EOF

    export CELEBORN_CONF_DIR="${conf_dir}"
    export CELEBORN_LOG_DIR="${log_dir}"
    export CELEBORN_PID_DIR="${pid_dir}"

    "${CELEBORN_HOME}/sbin/start-master.sh" >/dev/null 2>&1

    i=0
    http_code=""
    while [ "${i}" -lt 30 ]; do
        http_code="$(curl -s -m 2 -o "${WORKDIR}/conf.json" -w '%{http_code}' \
            "http://127.0.0.1:9098/api/v1/conf" 2>/dev/null || true)"
        [ "${http_code}" = "200" ] && break
        sleep 1
        i=$((i + 1))
    done
    if [ "${http_code}" != "200" ]; then
        echo "FAIL: master REST API did not become ready within 30s (last HTTP code: '${http_code}')"
        return 1
    fi
    if ! grep -q '"celeborn.master.endpoints"' "${WORKDIR}/conf.json" 2>/dev/null; then
        echo "FAIL: master REST API returned no expected configuration data"
        return 1
    fi

    "${CELEBORN_HOME}/sbin/start-worker.sh" >/dev/null 2>&1

    i=0
    workers=""
    while [ "${i}" -lt 30 ]; do
        workers="$(curl -s -m 2 "http://127.0.0.1:9098/api/v1/workers" 2>/dev/null || true)"
        if printf '%s' "${workers}" | grep -q '"workerState":"Normal"'; then
            echo "PASS: master REST API served configuration and worker registered with master"
            return 0
        fi
        sleep 1
        i=$((i + 1))
    done
    echo "FAIL: worker did not register with master within 30s"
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
