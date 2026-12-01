#!/bin/bash
# KunpengTest functional test for ovirt-engine (CLI / setup distribution).
#
# CI executes this file inside the image under test with --entrypoint bash and
# the script directory mounted read-only at /tmp/eptest. Injected env vars:
# EXPECTED_VERSION, DOCKER_NAMESPACE, DOCKER_PACKAGE, DOCKER_TAG, DOCKER_IMAGE.
#
# This image is not delivered as a ready-to-run service: the CMD is
# `engine-setup --help`, and a running engine still requires an interactive
# `engine-setup` run plus a PostgreSQL database. Functional assertions are
# therefore limited to the shipped CLI tools and version metadata.
#
# Version evidence: ovirt-engine ships no `--version` flag. The version is
# read from the Maven POM metadata installed by the upstream `make install-dev`
# build at /usr/local/share/maven-poms/ovirt-engine/root.pom; this is the same
# <version> that upstream version.mak uses to derive RPM_VERSION/DISPLAY_VERSION.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

ENGINE_POM="/usr/local/share/maven-poms/ovirt-engine/root.pom"
ENGINE_SETUP_BIN="/usr/local/bin/engine-setup"

test_version() {
    local version

    if [ ! -f "${ENGINE_POM}" ]; then
        printf 'FAIL: version metadata not found at %s\n' "${ENGINE_POM}"
        return 1
    fi

    version="$(sed -n 's|.*<version>\([^<]*\)</version>.*|\1|p' "${ENGINE_POM}" | head -n 1)"
    if [ -z "${version}" ]; then
        printf 'FAIL: could not parse <version> from %s\n' "${ENGINE_POM}"
        return 1
    fi

    if [ "${version}" != "${EXPECTED_VERSION}" ]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' "${EXPECTED_VERSION}" "${version}"
        return 1
    fi

    printf 'PASS: ovirt-engine version exactly %s\n' "${version}"
}

test_engine_setup_help() {
    local output rc

    if [ ! -x "${ENGINE_SETUP_BIN}" ]; then
        printf 'FAIL: engine-setup not executable at %s\n' "${ENGINE_SETUP_BIN}"
        return 1
    fi

    output="$("${ENGINE_SETUP_BIN}" --help 2>&1)"
    rc=$?

    if [ "${rc}" -ne 0 ]; then
        printf 'FAIL: engine-setup --help exited %s\n' "${rc}"
        return 1
    fi

    case "${output}" in
        *Usage:*)
            printf 'PASS: engine-setup --help printed usage\n'
            return 0
        ;;
    esac

    printf 'FAIL: engine-setup --help did not print usage\n'
    return 1
}

main() {
    local failures=0

    test_version || failures=$((failures + 1))
    test_engine_setup_help || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"