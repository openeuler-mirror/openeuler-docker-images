#!/bin/bash
# KunpengTest: version-evidence=upstream
#
# Apache Dubbo "quickstart" demo image. The image ships the dubbo-quickstart
# sample (source + Maven wrapper) together with a local Nacos registry; the demo
# service is built and launched at container start (see entrypoint.sh). Dubbo
# itself exposes no standalone --version CLI or package metadata in this image,
# so the release version is verified by the pipeline against the upstream
# apache/dubbo tag/commit evidence. This script runs real functional
# assertions only.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

NACOS_HOME="/home/nacos"
QUICKSTART_HOME="/home/dubbo-quickstart"
NACOS_PORT="8848"
DUBBO_PORT="50051"
DEMO_PATH="/org.apache.dubbo.samples.quickstart.dubbo.api.DemoService/sayHello/"

SERVICE_PID=""
WORKDIR=""
USE_SETSID=0

cleanup() {
    if [ -n "${SERVICE_PID}" ]; then
        if [ "${USE_SETSID}" -eq 1 ]; then
            kill -- -"${SERVICE_PID}" 2>/dev/null
        else
            kill "${SERVICE_PID}" 2>/dev/null
        fi
    fi
    if [ -x "${NACOS_HOME}/bin/shutdown.sh" ]; then
        (cd "${NACOS_HOME}" && sh bin/shutdown.sh >/dev/null 2>&1) || true
    fi
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

port_open() {
    (echo > "/dev/tcp/127.0.0.1/${1}") 2>/dev/null
}

test_java_runtime() {
    local out
    out="$(java -version 2>&1 || true)"
    if printf '%s' "${out}" | grep -Eq 'version "17'; then
        echo "PASS: Java 17 runtime is present and functional"
        return 0
    fi
    echo "FAIL: Java 17 runtime not detected: $(printf '%s' "${out}" | tr '\n' ' ')"
    return 1
}

test_quickstart_service() {
    local i resp

    if [ ! -f "${QUICKSTART_HOME}/mvnw" ] || [ ! -f "${QUICKSTART_HOME}/pom.xml.template" ]; then
        echo "FAIL: dubbo quickstart source not found under ${QUICKSTART_HOME}"
        return 1
    fi
    if [ ! -f "${NACOS_HOME}/bin/startup.sh" ]; then
        echo "FAIL: nacos distribution not found under ${NACOS_HOME}"
        return 1
    fi

    WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/dubbo-test.XXXXXX")"

    (cd "${NACOS_HOME}" && sh bin/startup.sh -m standalone >/dev/null 2>&1) || true
    for ((i = 0; i < 60; i++)); do
        if port_open "${NACOS_PORT}"; then break; fi
        sleep 1
    done
    if ! port_open "${NACOS_PORT}"; then
        echo "FAIL: nacos did not become ready on port ${NACOS_PORT}"
        return 1
    fi

    export DUBBO_VERSION="${DUBBO_VERSION:-${EXPECTED_VERSION}}"
    if ! (cd "${QUICKSTART_HOME}" && chmod a+x ./mvnw && envsubst < ./pom.xml.template > ./pom.xml); then
        echo "FAIL: failed to prepare the quickstart build (pom.xml / mvnw)"
        return 1
    fi

    if ! (cd "${QUICKSTART_HOME}" && ./mvnw clean install -Dmaven.test.skip) >"${WORKDIR}/build.log" 2>&1; then
        echo "FAIL: dubbo quickstart maven build failed"
        return 1
    fi

    cd "${QUICKSTART_HOME}" || { echo "FAIL: cannot enter ${QUICKSTART_HOME}"; return 1; }
    if command -v setsid >/dev/null 2>&1; then
        USE_SETSID=1
        setsid ./mvnw compile -pl quickstart-service exec:java \
            -Dexec.mainClass=org.apache.dubbo.samples.quickstart.QuickStartApplication \
            >"${WORKDIR}/service.log" 2>&1 &
        SERVICE_PID=$!
    else
        USE_SETSID=0
        ./mvnw compile -pl quickstart-service exec:java \
            -Dexec.mainClass=org.apache.dubbo.samples.quickstart.QuickStartApplication \
            >"${WORKDIR}/service.log" 2>&1 &
        SERVICE_PID=$!
    fi

    resp=""
    for ((i = 0; i < 60; i++)); do
        resp="$(wget -qO- --post-data='["Dubbo"]' \
            --header='Content-Type: application/json' \
            "http://127.0.0.1:${DUBBO_PORT}${DEMO_PATH}" 2>/dev/null || true)"
        if printf '%s' "${resp}" | grep -q 'Hello Dubbo'; then
            break
        fi
        sleep 2
    done

    if printf '%s' "${resp}" | grep -q 'Hello Dubbo'; then
        echo "PASS: Dubbo quickstart sayHello returned 'Hello Dubbo'"
        return 0
    fi
    echo "FAIL: sayHello did not return 'Hello Dubbo' (got: ${resp:-<empty>})"
    return 1
}

main() {
    local failures=0
    test_java_runtime || failures=$((failures + 1))
    test_quickstart_service || failures=$((failures + 1))
    if [ "${failures}" -eq 0 ]; then
        echo "ALL_TESTS_PASSED"
        return 0
    fi
    echo "TESTS_FAILED: ${failures} failure(s)"
    return 1
}

main "$@"
