#!/bin/bash
# KunpengTest functional test for Apache Iceberg.
#
# CI runs this script inside the image under test with --entrypoint bash and the
# script directory mounted read-only at /tmp/eptest (cwd). Injected env vars:
#   EXPECTED_VERSION (image version dir name), DOCKER_NAMESPACE, DOCKER_PACKAGE,
#   DOCKER_TAG, DOCKER_IMAGE.
#
# Apache Iceberg is shipped here as a compiled source tree at /opt/iceberg
# (ICEBERG_HOME). It has no daemon and no CLI entrypoint (CMD is /bin/bash), so
# there is no process to start. The authoritative release version ships in the
# upstream source tarball as /opt/iceberg/version.txt, which Gradle reads to
# version the compiled artifacts. The image is therefore verified by asserting
# (1) the exact release version, and (2) that the source was actually compiled
# into a valid, loadable library by disassembling the built iceberg-api and
# iceberg-core jars with the JDK javap tool.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

ICEBERG_HOME="/opt/iceberg"

test_version() {
    local v
    if [ ! -f "${ICEBERG_HOME}/version.txt" ]; then
        echo "FAIL: ${ICEBERG_HOME}/version.txt not found"
        return 1
    fi
    v="$(tr -d '[:space:]' < "${ICEBERG_HOME}/version.txt" 2>/dev/null || true)"
    if [ -n "${v}" ] && [ "${v}" = "${EXPECTED_VERSION}" ]; then
        echo "PASS: version.txt reports exactly ${EXPECTED_VERSION}"
        return 0
    fi
    echo "FAIL: expected version.txt '${EXPECTED_VERSION}', got '${v}'"
    return 1
}

test_compiled_library() {
    local api_jar core_jar out
    api_jar="${ICEBERG_HOME}/api/build/libs/iceberg-api-${EXPECTED_VERSION}.jar"
    core_jar="${ICEBERG_HOME}/core/build/libs/iceberg-core-${EXPECTED_VERSION}.jar"
    if [ ! -f "${api_jar}" ] || [ ! -f "${core_jar}" ]; then
        echo "FAIL: compiled jars missing under ${ICEBERG_HOME} for ${EXPECTED_VERSION}"
        return 1
    fi
    if ! command -v javap >/dev/null 2>&1; then
        echo "FATAL: javap not available to verify compiled artifacts"
        return 1
    fi
    out="$(javap -classpath "${api_jar}" org.apache.iceberg.Schema 2>&1 || true)"
    if ! printf '%s\n' "${out}" | grep -q 'class org.apache.iceberg.Schema'; then
        echo "FAIL: iceberg-api jar is not a valid compiled library (Schema missing)"
        return 1
    fi
    out="$(javap -classpath "${core_jar}" org.apache.iceberg.TableMetadata 2>&1 || true)"
    if ! printf '%s\n' "${out}" | grep -q 'class org.apache.iceberg.TableMetadata'; then
        echo "FAIL: iceberg-core jar is not a valid compiled library (TableMetadata missing)"
        return 1
    fi
    echo "PASS: compiled iceberg-api/iceberg-core ${EXPECTED_VERSION} expose public Iceberg classes"
    return 0
}

main() {
    local failures=0
    test_version          || failures=$((failures + 1))
    test_compiled_library || failures=$((failures + 1))
    if [ "${failures}" -eq 0 ]; then
        echo "ALL_TESTS_PASSED"
        return 0
    fi
    echo "TESTS_FAILED: ${failures} failure(s)"
    return 1
}

main "$@"