#!/bin/bash
# KunpengTest functional test for monolith (ByteDance recommendation framework).
#
# CI runs this file inside the image under test with --entrypoint bash and the
# script directory mounted read-only at /tmp/eptest. Injected env vars:
# EXPECTED_VERSION (image version dir name), DOCKER_NAMESPACE, DOCKER_PACKAGE,
# DOCKER_TAG, DOCKER_IMAGE.
#
# monolith is a TensorFlow-based deep learning framework shipped here as a git
# source checkout: the Dockerfile installs build toolchain (bazelisk, python,
# gcc, java, ...) and does `git clone ... && git checkout ${VERSION}` into
# /monolith (clone happens at the default WORKDIR "/"), then sets WORKDIR to
# /workspace/monolith. There is no long-running service and no compiled binary,
# so:
#   * the version is asserted from the git checkout (commit SHA or "master");
#   * the functional case executes monolith's own pure-Python path-resolution
#     module monolith/path_utils.py (find_main/get_libops_path), which imports
#     only "os" and therefore runs without TensorFlow/bazel.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

REPO_DIR="/monolith"
PKG_DIR="${REPO_DIR}/monolith"

test_version() {
    local short full branch
    if [ ! -d "${REPO_DIR}/.git" ]; then
        printf 'FAIL: monolith git checkout not found at %s\n' "${REPO_DIR}"
        return 1
    fi
    short="$(git -C "${REPO_DIR}" rev-parse --short=7 HEAD 2>/dev/null || true)"
    full="$(git -C "${REPO_DIR}" rev-parse HEAD 2>/dev/null || true)"
    branch="$(git -C "${REPO_DIR}" rev-parse --abbrev-ref HEAD 2>/dev/null || true)"
    if [ -n "${short}" ] && [ "${short}" = "${EXPECTED_VERSION}" ]; then
        printf 'PASS: monolith version %s (git commit)\n' "${short}"
        return 0
    fi
    if [ -n "${full}" ] && [ "${full}" = "${EXPECTED_VERSION}" ]; then
        printf 'PASS: monolith version %s (git commit)\n' "${full}"
        return 0
    fi
    if [ -n "${branch}" ] && [ "${branch}" = "${EXPECTED_VERSION}" ]; then
        printf 'PASS: monolith version %s (git branch)\n' "${branch}"
        return 0
    fi
    printf 'FAIL: expected version %s, got commit=<%s> branch=<%s>\n' \
        "${EXPECTED_VERSION}" "${short}" "${branch}"
    return 1
}

test_source_layout() {
    local workspace pkg_init
    workspace="${REPO_DIR}/WORKSPACE"
    pkg_init="${PKG_DIR}/__init__.py"
    if [ -s "${workspace}" ] && [ -s "${pkg_init}" ]; then
        printf 'PASS: monolith source checkout complete (%s)\n' "${REPO_DIR}"
        return 0
    fi
    printf 'FAIL: monolith source files missing or empty (WORKSPACE=%s pkg_init=%s)\n' \
        "$([ -s "${workspace}" ] && printf present || printf missing)" \
        "$([ -s "${pkg_init}" ] && printf present || printf missing)"
    return 1
}

test_path_resolution() {
    local py_path out base libpath
    py_path="${PKG_DIR}/path_utils.py"
    if [ ! -f "${py_path}" ]; then
        printf 'FAIL: monolith path_utils.py not found at %s\n' "${py_path}"
        return 1
    fi
    if ! command -v python3 >/dev/null 2>&1; then
        printf 'FAIL: python3 not found, cannot exercise monolith path_utils\n'
        return 1
    fi
    out="$(python3 -c '
import importlib.util, sys
spec = importlib.util.spec_from_file_location("path_utils", sys.argv[1])
m = importlib.util.module_from_spec(spec)
spec.loader.exec_module(m)
print(m.find_main())
print(m.get_libops_path("monolith"))
' "${py_path}" 2>&1 || true)"
    { IFS= read -r base; IFS= read -r libpath; } <<< "${out}"
    if [ "${base}" = "${REPO_DIR}" ] && [ "${libpath}" = "${PKG_DIR}" ]; then
        printf 'PASS: monolith path_utils resolves base=%s lib=%s\n' \
            "${base}" "${libpath}"
        return 0
    fi
    printf 'FAIL: path_utils resolved base=<%s> lib=<%s> (expected %s / %s)\n' \
        "${base}" "${libpath}" "${REPO_DIR}" "${PKG_DIR}"
    return 1
}

main() {
    local failures=0
    test_version         || failures=$((failures + 1))
    test_source_layout   || failures=$((failures + 1))
    test_path_resolution || failures=$((failures + 1))
    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"