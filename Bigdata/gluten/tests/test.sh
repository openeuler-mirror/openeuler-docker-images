#!/bin/bash
# KunpengTest functional test for Apache Gluten.
#
# CI runs this file inside the image under test with --entrypoint bash and the
# script directory mounted read-only at /tmp/eptest. Injected env vars:
# EXPECTED_VERSION, DOCKER_NAMESPACE, DOCKER_PACKAGE, DOCKER_TAG, DOCKER_IMAGE.
#
# Gluten is a native acceleration library for Spark, not a service or CLI: the
# image keeps the upstream source tree at ${GLU_HOME} and the Maven build
# products under ${GLU_HOME}/dist/jars (Dockerfile: find . -name "*.jar" -exec
# cp ... /opt/gluten/dist/jars/). There is therefore no daemon to start. The
# authoritative release version ships in the root Maven project descriptor
# pom.xml cloned from the upstream v${VERSION} tag, so it is compared exactly
# against EXPECTED_VERSION. Functional assertions then verify that the built
# JARs actually contain the documented Gluten Spark plugin entry classes that
# users enable via spark.plugins=org.apache.gluten.GlutenPlugin.
#
# The runtime stage only installs java-17-openjdk-headless (no jar/javac/unzip
# tooling), so JAR contents are inspected through the ZIP central directory
# entry names, which are stored uncompressed and can be matched with grep -a.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

GLU_HOME="${GLU_HOME:-/opt/gluten}"
GLU_HOME="${GLU_HOME%/}"
POM="${GLU_HOME}/pom.xml"
JARS_DIR="${GLU_HOME}/dist/jars"

PLUGIN_CLASS="org/apache/gluten/GlutenPlugin.class"
EXTENSION_CLASS="org/apache/gluten/extension/GlutenSessionExtensions.class"

pom_version() {
    grep -A1 '<artifactId>gluten-parent</artifactId>' "${POM}" 2>/dev/null \
        | grep '<version>' \
        | head -n 1 \
        | sed -n 's@.*<version>\([^<]*\)</version>.*@\1@p'
}

test_version() {
    local ver
    if [ ! -f "${POM}" ]; then
        echo "FAIL: release descriptor ${POM} not found"
        return 1
    fi
    ver="$(pom_version)"
    if [ -z "${ver}" ]; then
        echo "FAIL: could not read Gluten version from ${POM}"
        return 1
    fi
    if [ "${ver}" = "${EXPECTED_VERSION}" ]; then
        echo "PASS: gluten-parent project version is exactly ${EXPECTED_VERSION}"
        return 0
    fi
    echo "FAIL: expected version ${EXPECTED_VERSION}, got '${ver}'"
    return 1
}

test_plugin_artifacts() {
    local jar count=0 matched=""
    if [ ! -d "${JARS_DIR}" ]; then
        echo "FAIL: artifact directory ${JARS_DIR} not found"
        return 1
    fi
    for jar in "${JARS_DIR}"/*.jar; do
        if [ ! -f "${jar}" ]; then
            continue
        fi
        count=$((count + 1))
        if grep -aqF "${PLUGIN_CLASS}" "${jar}" \
            && grep -aqF "${EXTENSION_CLASS}" "${jar}"; then
            matched="${jar}"
            break
        fi
    done
    if [ "${count}" -eq 0 ]; then
        echo "FAIL: no JAR artifacts found under ${JARS_DIR}"
        return 1
    fi
    if [ -z "${matched}" ]; then
        echo "FAIL: none of the ${count} JAR(s) under ${JARS_DIR} contains ${PLUGIN_CLASS} and ${EXTENSION_CLASS}"
        return 1
    fi
    echo "PASS: built JAR $(basename "${matched}") contains GlutenPlugin and GlutenSessionExtensions classes"
    return 0
}

main() {
    local failures=0
    test_version          || failures=$((failures + 1))
    test_plugin_artifacts || failures=$((failures + 1))
    if [ "${failures}" -eq 0 ]; then
        echo "ALL_TESTS_PASSED"
        return 0
    fi
    echo "TESTS_FAILED: ${failures} failure(s)"
    return 1
}

main "$@"
