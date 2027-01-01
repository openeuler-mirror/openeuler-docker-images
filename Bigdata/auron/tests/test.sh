#!/bin/bash
# KunpengTest functional test for auron.
#
# CI executes this file inside the image under test with --entrypoint bash and
# the script directory mounted read-only at /tmp/eptest. Injected env vars:
# EXPECTED_VERSION, DOCKER_NAMESPACE, DOCKER_PACKAGE, DOCKER_TAG, DOCKER_IMAGE.
#
# Auron is a Spark acceleration library, not a service or CLI: the image ships
# only the shaded release JAR(s) under /opt/auron (Dockerfile:
#   COPY --from=builder /build/target/*.jar /opt/auron/
# ) plus the JDK. The upstream Maven build names the release artifact
#   auron-<shim>_<scala>-<releaseMode>-<os>-<project.version>.jar
# (see dev/mvn-build-helper/assembly/pom.xml "copy-fat-jar" goal), so the release
# version (${project.version}) is recorded in the artifact filename and is
# compared exactly against EXPECTED_VERSION below. Functional assertions then
# verify the JAR really contains the documented Spark entry-point classes that
# users wire into spark-defaults.conf.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

APP_DIR="/opt/auron"

find_auron_jar() {
    local f
    for f in "${APP_DIR}"/auron-spark-*.jar; do
        [ -e "${f}" ] || continue
        printf '%s\n' "${f}"
        return 0
    done
    for f in "${APP_DIR}"/*.jar; do
        [ -e "${f}" ] || continue
        printf '%s\n' "${f}"
        return 0
    done
    return 1
}

test_version() {
    local jar tokens t
    jar="$(find_auron_jar)"
    if [ -z "${jar}" ]; then
        echo "FAIL: no auron jar found under ${APP_DIR}"
        return 1
    fi
    tokens="$(basename "${jar}" | grep -oE '[0-9]+\.[0-9]+\.[0-9]+')"
    for t in ${tokens}; do
        if [ "${t}" = "${EXPECTED_VERSION}" ]; then
            echo "PASS: auron release artifact version ${EXPECTED_VERSION} (jar: $(basename "${jar}"))"
            return 0
        fi
    done
    echo "FAIL: expected auron version ${EXPECTED_VERSION}, jar '$(basename "${jar}")' version tokens: '${tokens}'"
    return 1
}

test_auron_classes() {
    local jar out
    if ! command -v jar >/dev/null 2>&1; then
        echo "FATAL: 'jar' (from JDK) is required but not found"
        return 1
    fi
    jar="$(find_auron_jar)"
    if [ -z "${jar}" ]; then
        echo "FAIL: no auron jar found under ${APP_DIR}"
        return 1
    fi
    out="$(jar tf "${jar}" 2>&1)"
    if printf '%s\n' "${out}" | grep -Fq 'org/apache/spark/sql/auron/AuronSparkSessionExtension.class' \
        && printf '%s\n' "${out}" | grep -Fq 'org/apache/spark/sql/execution/auron/shuffle/AuronShuffleManager.class'; then
        echo "PASS: auron Spark extension and shuffle manager classes present in jar"
        return 0
    fi
    echo "FAIL: expected AuronSparkSessionExtension / AuronShuffleManager classes missing from $(basename "${jar}")"
    return 1
}

main() {
    local failures=0
    test_version || failures=$((failures + 1))
    test_auron_classes || failures=$((failures + 1))
    if [ "${failures}" -eq 0 ]; then
        echo "ALL_TESTS_PASSED"
        return 0
    fi
    echo "TESTS_FAILED: ${failures} failure(s)"
    return 1
}

main "$@"
