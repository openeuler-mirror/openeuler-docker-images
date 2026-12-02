#!/bin/bash
# KunpengTest: version-evidence=upstream
#
# Functional test for 3fs (Fire-Flyer File System).
#
# CI executes this file inside the image under test with `--entrypoint bash` and
# the script directory mounted read-only at /tmp/eptest. Injected env vars:
# EXPECTED_VERSION (image version dir name, i.e. the upstream 3fs git commit sha
# such as "2dcbff5"), DOCKER_NAMESPACE, DOCKER_PACKAGE, DOCKER_TAG, DOCKER_IMAGE.
#
# 3fs does not report a semantic version string. The build system
# (cmake/GitVersion.cmake + src/common/utils/VersionInfo.cc.in) compiles the git
# commit hash of the checked-out upstream source into every service binary. The
# `--release_version` flag (src/common/app/gflags.cc) prints that embedded commit
# hash. We therefore verify the immutable build identifier (commit sha) embedded
# in the built binary is consistent with EXPECTED_VERSION, and that the shipped
# service binaries are present and executable. The full commit sha is cross-checked
# against upstream evidence by the pipeline, not here.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BIN_DIR="/opt/3fs/bin"

test_release_version() {
    local bin="${BIN_DIR}/mgmtd_main"
    local out hash

    if [ ! -x "${bin}" ]; then
        echo "FAIL: ${bin} not found or not executable"
        return 1
    fi

    out="$("${bin}" --release_version 2>/dev/null)"
    if [ -z "${out}" ]; then
        echo "FAIL: mgmtd_main --release_version produced no output"
        return 1
    fi

    hash="$(printf '%s\n' "${out}" | sed -n 's/^Hash: *//p' | tr -d '[:space:]')"
    if [ -z "${hash}" ]; then
        echo "FAIL: could not parse commit hash from --release_version output"
        return 1
    fi

    case "${hash}" in
        "${EXPECTED_VERSION}"*)
            echo "PASS: mgmtd_main reports commit hash consistent with ${EXPECTED_VERSION}"
            return 0
            ;;
    esac

    echo "FAIL: expected commit hash to start with ${EXPECTED_VERSION}, got '${hash}'"
    return 1
}

test_service_binaries() {
    local bin

    for bin in mgmtd_main meta_main storage_main; do
        if [ ! -x "${BIN_DIR}/${bin}" ]; then
            echo "FAIL: ${bin} not found or not executable in ${BIN_DIR}"
            return 1
        fi
    done

    echo "PASS: mgmtd_main, meta_main and storage_main service binaries are present and executable"
    return 0
}

main() {
    local failures=0

    test_release_version || failures=$((failures + 1))
    test_service_binaries || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        echo "ALL_TESTS_PASSED"
        return 0
    fi
    echo "TESTS_FAILED: ${failures} failure(s)"
    return 1
}

main "$@"
