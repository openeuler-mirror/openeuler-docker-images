#!/bin/bash
# KunpengTest functional test for pfordelta.
#
# CI executes this file inside the image under test with --entrypoint bash and
# the script directory mounted read-only at /tmp/eptest. Injected env vars:
# EXPECTED_VERSION (image version dir name), DOCKER_NAMESPACE, DOCKER_PACKAGE,
# DOCKER_TAG, DOCKER_IMAGE.
#
# pfordelta is a C library (Simple16 / PForDelta integer compression) built from
# a git checkout of diegocaro/compression at ${EXPECTED_VERSION}. The image ships
# a single example executable `howtouse` that compresses a hard-coded integer
# array and prints the resulting compressed size and each compressed word.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

APP_NAME="pfordelta"
SRC_DIR="/opt/compression"

find_howtouse() {
    command -v howtouse 2>/dev/null && return 0
    local p
    for p in /usr/local/bin/howtouse /usr/bin/howtouse; do
        if [ -x "${p}" ]; then
            printf '%s\n' "${p}"
            return 0
        fi
    done
    return 1
}

# pfordelta has no --version. The image is built from a git checkout at
# ${EXPECTED_VERSION} (a commit-ish or a branch name), so the authoritative
# version is the checked-out revision in /opt/compression.
test_version() {
    local short branch
    if [ ! -d "${SRC_DIR}/.git" ]; then
        printf 'FAIL: source checkout not found at %s\n' "${SRC_DIR}"
        return 1
    fi
    short="$(git -C "${SRC_DIR}" rev-parse --short HEAD 2>/dev/null || true)"
    branch="$(git -C "${SRC_DIR}" rev-parse --abbrev-ref HEAD 2>/dev/null || true)"
    if [ "${short}" = "${EXPECTED_VERSION}" ] || [ "${branch}" = "${EXPECTED_VERSION}" ]; then
        printf 'PASS: %s source revision matches %s\n' "${APP_NAME}" "${EXPECTED_VERSION}"
        return 0
    fi
    printf 'FAIL: expected %s revision %s, got short=%s branch=%s\n' \
        "${APP_NAME}" "${EXPECTED_VERSION}" "${short}" "${branch}"
    return 1
}

test_core_function() {
    local bin out rc first reported binary_lines line
    bin="$(find_howtouse)" || {
        printf 'FAIL: howtouse binary not found\n'
        return 1
    }
    out="$("${bin}" 2>&1)"
    rc=$?
    if [ "${rc}" -ne 0 ]; then
        printf 'FAIL: howtouse exited %s\n' "${rc}"
        return 1
    fi
    first="$(printf '%s\n' "${out}" | sed -n '1p')"
    reported="$(printf '%s' "${first}" | sed -n 's/^new size: \([0-9][0-9]*\)$/\1/p')"
    if [ -z "${reported}" ]; then
        printf 'FAIL: unexpected howtouse output: %s\n' \
            "$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-200)"
        return 1
    fi
    binary_lines=0
    while IFS= read -r line; do
        [ -n "${line}" ] || continue
        if printf '%s' "${line}" | grep -Eq '^[01 ]+$'; then
            binary_lines=$((binary_lines + 1))
        fi
    done < <(printf '%s\n' "${out}" | sed -n '2,$p')
    if [ "${binary_lines}" -eq "${reported}" ]; then
        printf 'PASS: %s compressed the demo array into %s words\n' "${APP_NAME}" "${reported}"
        return 0
    fi
    printf 'FAIL: expected %s compressed words, got %s binary lines\n' \
        "${reported}" "${binary_lines}"
    return 1
}

main() {
    local failures=0
    test_version       || failures=$((failures + 1))
    test_core_function || failures=$((failures + 1))
    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"
