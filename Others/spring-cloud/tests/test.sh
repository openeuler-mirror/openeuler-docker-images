#!/bin/bash
# KunpengTest functional test for spring-cloud (spring-cloud-commons library image).
#
# CI executes this file inside the image with --entrypoint bash and the script
# directory mounted read-only at /tmp/eptest. Injected env vars: EXPECTED_VERSION
# (image version dir name), DOCKER_NAMESPACE, DOCKER_PACKAGE, DOCKER_TAG,
# DOCKER_IMAGE.
#
# spring-cloud-commons is a Java library built from source via
# `./mvnw clean install`. The Dockerfile keeps the source tree and the built
# artifacts, so the test verifies (1) the exact release version of the built
# jar (derived from the upstream pom.xml <version>, i.e. package metadata) and
# (2) that the jar contains the core service-discovery API.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

SPRING_CLOUD_HOME="/spring-cloud-commons"
CORE_MODULE="${SPRING_CLOUD_HOME}/spring-cloud-commons"

core_jar_path() {
    ls "${CORE_MODULE}"/target/spring-cloud-commons-*.jar 2>/dev/null \
        | grep -v -- '-tests.jar' \
        | grep -v -- '-sources.jar' \
        | grep -v -- '-javadoc.jar' \
        | head -n 1
}

test_version() {
    local jar version
    jar="$(core_jar_path)"
    if [ -z "${jar}" ] || [ ! -s "${jar}" ]; then
        printf 'FAIL: no spring-cloud-commons jar in %s/target\n' "${CORE_MODULE}"
        return 1
    fi
    version="$(basename "${jar}")"
    version="${version#spring-cloud-commons-}"
    version="${version%.jar}"
    if [ "${version}" = "${EXPECTED_VERSION}" ]; then
        printf 'PASS: spring-cloud-commons artifact version %s\n' "${version}"
        return 0
    fi
    printf 'FAIL: expected spring-cloud-commons version %s, got %s\n' \
        "${EXPECTED_VERSION}" "${version}"
    return 1
}

test_core_function() {
    local jar listing
    jar="$(core_jar_path)"
    if [ -z "${jar}" ] || [ ! -s "${jar}" ]; then
        printf 'FAIL: no spring-cloud-commons jar in %s/target\n' "${CORE_MODULE}"
        return 1
    fi
    listing="$(jar tf "${jar}" 2>/dev/null)"
    if printf '%s\n' "${listing}" \
        | grep -q '^org/springframework/cloud/client/discovery/DiscoveryClient.class$'; then
        printf 'PASS: spring-cloud-commons jar provides DiscoveryClient API\n'
        return 0
    fi
    printf 'FAIL: DiscoveryClient.class missing from %s\n' "${jar}"
    return 1
}

main() {
    local failures=0
    test_version || failures=$((failures + 1))
    test_core_function || failures=$((failures + 1))
    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"