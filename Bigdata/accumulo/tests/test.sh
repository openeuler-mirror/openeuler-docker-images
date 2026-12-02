#!/bin/bash
# KunpengTest functional test for Apache Accumulo.
#
# CI mounts this script read-only at /tmp/eptest and executes it inside the
# image under test with --entrypoint bash. Injected env vars: EXPECTED_VERSION
# (image version dir name), DOCKER_NAMESPACE, DOCKER_PACKAGE, DOCKER_TAG and
# DOCKER_IMAGE.
#
# The Accumulo binary distribution is launched through the "accumulo" launcher
# (installed at ${ACCUMULO_HOME}/bin and on PATH). This test asserts the exact
# release version reported by the Accumulo runtime and that the launcher can
# assemble the full runtime classpath from the bundled HADOOP_HOME and
# ZOOKEEPER_HOME dependencies configured in the Dockerfile.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

# Environment locations are declared as ENV in the Dockerfile; keep the same
# fallbacks so the assertions match the image layout even if an env var is unset.
ACCUMULO_HOME="${ACCUMULO_HOME:-/usr/local/accumulo}"
ACCUMULO_HOME="${ACCUMULO_HOME%/}"
HADOOP_HOME="${HADOOP_HOME:-/usr/local/hadoop}"
HADOOP_HOME="${HADOOP_HOME%/}"
ZOOKEEPER_HOME="${ZOOKEEPER_HOME:-/usr/local/zookeeper}"
ZOOKEEPER_HOME="${ZOOKEEPER_HOME%/}"

test_version() {
    local out line
    out="$(accumulo version 2>&1 || true)"
    if [ -z "${out}" ]; then
        echo "FAIL: accumulo version produced no output"
        return 1
    fi
    # accumulo version prints the release version (Constants.VERSION) on its own
    # line; match a whitespace-normalised line with full equality.
    while IFS= read -r line; do
        line="$(printf '%s' "${line}" | tr -d '[:space:]')"
        if [ -n "${line}" ] && [ "${line}" = "${EXPECTED_VERSION}" ]; then
            echo "PASS: accumulo reports exact version ${EXPECTED_VERSION}"
            return 0
        fi
    done <<< "${out}"
    echo "FAIL: expected accumulo version ${EXPECTED_VERSION}, got: $(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-300)"
    return 1
}

test_classpath() {
    local cp
    cp="$(accumulo classpath 2>&1 || true)"
    if [ -z "${cp}" ]; then
        echo "FAIL: accumulo classpath produced empty output"
        return 1
    fi

    if ! printf '%s' "${cp}" | grep -qF -- "${ACCUMULO_HOME}/lib"; then
        echo "FAIL: classpath does not reference accumulo lib dir ${ACCUMULO_HOME}/lib"
        return 1
    fi
    if ! printf '%s' "${cp}" | grep -qF -- "${HADOOP_HOME}/share/hadoop/client"; then
        echo "FAIL: classpath does not reference hadoop client jars ${HADOOP_HOME}/share/hadoop/client"
        return 1
    fi
    if ! printf '%s' "${cp}" | grep -qF -- "${ZOOKEEPER_HOME}/"; then
        echo "FAIL: classpath does not reference zookeeper dir ${ZOOKEEPER_HOME}/"
        return 1
    fi
    echo "PASS: accumulo classpath resolved accumulo, hadoop and zookeeper dependencies"
    return 0
}

main() {
    local failures=0
    test_version || failures=$((failures + 1))
    test_classpath || failures=$((failures + 1))
    if [ "${failures}" -eq 0 ]; then
        echo "ALL_TESTS_PASSED"
        return 0
    fi
    echo "TESTS_FAILED: ${failures} failure(s)"
    return 1
}

main "$@"