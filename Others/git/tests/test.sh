#!/bin/bash
# KunpengTest functional test for git.

set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

GIT_BIN="git"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
        WORK_DIR=""
    fi
}
trap cleanup EXIT

test_version() {
    local output rc actual_version

    if ! command -v "${GIT_BIN}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${GIT_BIN}" >&2
        return 1
    fi

    if output="$("${GIT_BIN}" --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: git --version exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    actual_version="${output#git version }"
    if [[ "${output}" != "git version ${actual_version}" || "${actual_version}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<git version %s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${output}"
}

test_core_function() {
    local repo content expected_content rc

    WORK_DIR="$(mktemp -d)" || {
        printf 'FAIL: mktemp -d failed\n' >&2
        return 1
    }
    repo="${WORK_DIR}/repo"

    if ! "${GIT_BIN}" init -q "${repo}" >/dev/null 2>&1; then
        printf 'FAIL: git init failed in %s\n' "${repo}" >&2
        return 1
    fi

    if ! "${GIT_BIN}" -C "${repo}" config set user.email "test@example.com" >/dev/null 2>&1; then
        printf 'FAIL: git config set user.email failed\n' >&2
        return 1
    fi

    if ! "${GIT_BIN}" -C "${repo}" config set user.name "Test User" >/dev/null 2>&1; then
        printf 'FAIL: git config set user.name failed\n' >&2
        return 1
    fi

    printf 'hello from git test\n' > "${repo}/file.txt"

    if ! "${GIT_BIN}" -C "${repo}" add file.txt >/dev/null 2>&1; then
        printf 'FAIL: git add failed\n' >&2
        return 1
    fi

    if ! "${GIT_BIN}" -C "${repo}" commit -q -m "initial commit" >/dev/null 2>&1; then
        printf 'FAIL: git commit failed\n' >&2
        return 1
    fi

    if content="$("${GIT_BIN}" -C "${repo}" show HEAD:file.txt 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: git show HEAD:file.txt exited %s: %s\n' "${rc}" "${content}" >&2
        return 1
    fi
    expected_content="hello from git test"
    if [[ "${content}" != "${expected_content}" ]]; then
        printf 'FAIL: committed blob content mismatch: expected=<%s> actual=<%s>\n' \
            "${expected_content}" "${content}" >&2
        return 1
    fi

    printf 'PASS: init/config/add/commit/show round-trip\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_core_function; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
