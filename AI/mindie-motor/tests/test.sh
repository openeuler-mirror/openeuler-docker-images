#!/bin/bash
# KunpengTest functional test for mindie-motor (version and artifacts only).
#
# CI executes this file inside the image under test with --entrypoint bash and
# the script directory mounted read-only at /tmp/eptest. Injected env vars:
# EXPECTED_VERSION (image version dir name), DOCKER_NAMESPACE, DOCKER_PACKAGE,
# DOCKER_TAG, DOCKER_IMAGE.
#
# No NPU is required: only package metadata and built artifacts are checked.
#
# The build stamps IMAGE_VERSION into motor.__version__, so the installed
# package version must equal the leading component of the image version
# directory name (3.3.0b1 for 3.3.0b1-vllm_ascend0.32.0rc1-a5-python3.12).

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

APP_NAME="mindie-motor"
EXPECTED_PKG_VERSION="${EXPECTED_VERSION%%-*}"

# 1) motor package version (no import, metadata only)
test_package_version() {
    local ver
    ver="$(python3 -c "from importlib.metadata import version; print(version('motor'))" 2>/dev/null)"
    if [ -z "${ver}" ]; then
        printf 'FAIL: %s produced no version output\n' "${APP_NAME}"
        return 1
    fi

    if [ "${ver}" = "${EXPECTED_PKG_VERSION}" ]; then
        printf 'PASS: %s package version %s matches %s\n' "${APP_NAME}" "${ver}" "${EXPECTED_VERSION}"
        return 0
    fi
    printf 'FAIL: %s package version %s, expected %s (image %s)\n' \
        "${APP_NAME}" "${ver}" "${EXPECTED_PKG_VERSION}" "${EXPECTED_VERSION}"
    return 1
}

# 2) built kv-conductor artifact exists (locate without importing motor)
test_kv_conductor_artifact() {
    local origin bin
    origin="$(python3 -c "import importlib.util,os; s=importlib.util.find_spec('motor'); print(os.path.dirname(s.origin) if s and s.origin else '')" 2>/dev/null)"
    bin="${origin}/kv_conductor/bin/kv-conductor"
    if [ -n "${origin}" ] && [ -x "${bin}" ]; then
        printf 'PASS: %s kv-conductor artifact present\n' "${APP_NAME}"
        return 0
    fi
    printf 'FAIL: %s kv-conductor artifact missing (%s)\n' "${APP_NAME}" "${bin}"
    return 1
}

main() {
    local failures=0
    test_package_version || failures=$((failures + 1))
    test_kv_conductor_artifact || failures=$((failures + 1))
    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"
