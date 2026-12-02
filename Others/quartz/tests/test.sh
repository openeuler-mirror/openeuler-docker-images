#!/bin/bash
# KunpengTest functional test for quartz.
#
# CI runs this file inside the image under test with `--entrypoint bash` and the
# script directory mounted read-only at /tmp/eptest (workdir /tmp/eptest).
# Injected env: EXPECTED_VERSION, DOCKER_NAMESPACE, DOCKER_PACKAGE, DOCKER_TAG,
# DOCKER_IMAGE.
#
# quartz is a Java job-scheduling library. This image packages a demo scheduler
# (QuartzDemo) built by Maven and shaded into a runnable jar. Version is
# asserted against the quartz artifact's Maven release metadata (pom.properties
# bundled inside the demo jar), and function is asserted by actually starting
# the scheduler and observing the scheduled job fire with its JobDataMap
# parameter.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

QUARTZ_JAR="/opt/quartz/target/quartz-demo-1.0-SNAPSHOT.jar"
QUARTZ_POM_PROPS="META-INF/maven/org.quartz-scheduler/quartz/pom.properties"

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

WORKDIR="$(mktemp -d)"

test_version() {
    local props version=""
    if [ ! -f "${QUARTZ_JAR}" ]; then
        echo "FAIL: quartz demo jar not found: ${QUARTZ_JAR}"
        return 1
    fi
    ( cd "${WORKDIR}" && jar xf "${QUARTZ_JAR}" "${QUARTZ_POM_PROPS}" 2>/dev/null )
    props="${WORKDIR}/${QUARTZ_POM_PROPS}"
    if [ -f "${props}" ]; then
        version="$(sed -n 's/^[[:space:]]*version=//p' "${props}" | sed -n '1p')"
    fi
    if [ -n "${version}" ] && [ "${version}" = "${EXPECTED_VERSION}" ]; then
        echo "PASS: quartz artifact version ${version}"
        return 0
    fi
    echo "FAIL: expected quartz version ${EXPECTED_VERSION}, got '${version:-<none>}'"
    return 1
}

test_scheduler_runs() {
    local log attempts=0
    if [ ! -f "${QUARTZ_JAR}" ]; then
        echo "FAIL: quartz demo jar not found: ${QUARTZ_JAR}"
        return 1
    fi
    log="${WORKDIR}/quartz-demo.log"
    java -jar "${QUARTZ_JAR}" >"${log}" 2>&1 &
    SERVER_PID=$!

    while [ "${attempts}" -lt 30 ]; do
        if grep -q "SimpleJob is executed at:" "${log}" 2>/dev/null \
            && grep -q "Job parameter: Hello, Quartz!" "${log}" 2>/dev/null; then
            echo "PASS: scheduled job executed and passed JobDataMap parameter"
            return 0
        fi
        attempts=$((attempts + 1))
        sleep 1
    done

    echo "FAIL: scheduler did not run the scheduled job within 30s"
    return 1
}

main() {
    local failures=0
    test_version        || failures=$((failures + 1))
    test_scheduler_runs || failures=$((failures + 1))
    if [ "${failures}" -eq 0 ]; then
        echo "ALL_TESTS_PASSED"
        return 0
    fi
    echo "TESTS_FAILED: ${failures} failure(s)"
    return 1
}

main "$@"