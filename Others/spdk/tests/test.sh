#!/bin/bash
# KunpengTest functional test for the openEuler SPDK image.
#
# CI executes this file inside the image with `--entrypoint bash` and the script
# directory mounted read-only at /tmp/eptest. SPDK's default entrypoint (which
# runs the full unit-test suite) is therefore NOT started automatically, so this
# script drives its own assertions.
#
# Version evidence: /opt/spdk/VERSION is the upstream, checked-in SPDK release
# version file (cloned from tag v<version>). SPDK's own build consumes it to
# generate include/spdk/version.h and the compiled-in SPDK_VERSION_STRING
# (e.g. "SPDK v26.09"). It is not a Dockerfile-written label and is not derived
# from DOCKER_TAG, so it is legitimate upstream version evidence.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

SPDK_ROOT="/opt/spdk"
BIT_ARRAY_UT="${SPDK_ROOT}/test/unit/lib/util/bit_array.c/bit_array_ut"

spdk_release_version() {
    local raw major minor
    raw="$(tr -d '[:space:]' < "${SPDK_ROOT}/VERSION" 2>/dev/null)"
    [ -n "${raw}" ] || return 1
    raw="${raw%%-*}"                 # drop any "-suffix" (e.g. "-pre")
    major="${raw%%.*}"
    minor="${raw#*.}"; minor="${minor%%.*}"
    # SPDK renders the month as two digits when < 10 ("26.09"), per
    # include/spdk/version.h.in (SPDK_VERSION_MINOR_STRING).
    if [ "$((10#${minor}))" -lt 10 ]; then
        printf '%d.0%d\n' "$((10#${major}))" "$((10#${minor}))"
    else
        printf '%d.%d\n' "$((10#${major}))" "$((10#${minor}))"
    fi
}

test_version() {
    local reported
    if [ ! -f "${SPDK_ROOT}/VERSION" ]; then
        echo "FAIL: SPDK version file not found: ${SPDK_ROOT}/VERSION"
        return 1
    fi
    reported="$(spdk_release_version)" || {
        echo "FAIL: could not parse SPDK version from ${SPDK_ROOT}/VERSION"
        return 1
    }
    if [ "${reported}" = "${EXPECTED_VERSION}" ]; then
        echo "PASS: exact SPDK version ${reported}"
        return 0
    fi
    echo "FAIL: expected SPDK ${EXPECTED_VERSION}, got ${reported}"
    return 1
}

test_core_function() {
    local out rc
    if [ ! -x "${BIT_ARRAY_UT}" ]; then
        echo "FAIL: SPDK unit-test binary not found or not executable: ${BIT_ARRAY_UT}"
        return 1
    fi
    out="$("${BIT_ARRAY_UT}" 2>&1)"
    rc=$?
    if [ "${rc}" -ne 0 ]; then
        echo "FAIL: ${BIT_ARRAY_UT##*/} exited ${rc}: $(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-200)"
        return 1
    fi
    echo "PASS: SPDK bit_array unit test executed successfully (exit 0)"
    return 0
}

main() {
    local failures=0
    test_version || failures=$((failures + 1))
    test_core_function || failures=$((failures + 1))
    if [ "${failures}" -eq 0 ]; then
        echo "ALL_TESTS_PASSED"
        return 0
    fi
    echo "TESTS_FAILED: ${failures} failure(s)"
    return 1
}

main "$@"
