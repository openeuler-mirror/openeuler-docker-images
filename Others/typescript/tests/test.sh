#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

fail() {
    printf 'FAIL: %s\n' "$*" >&2
}

ensure_work_dir() {
    if [[ -z "${WORK_DIR}" ]]; then
        WORK_DIR="$(mktemp -d /tmp/typescript-test.XXXXXX)" || {
            fail "cannot create temporary working directory"
            return 1
        }
    fi
}

test_version() {
    local output rc

    if ! command -v tsc >/dev/null 2>&1; then
        fail "binary not found: tsc"
        return 1
    fi

    if output="$(tsc --version 2>&1)"; then
        :
    else
        rc=$?
        fail "tsc --version exited ${rc}: ${output}"
        return 1
    fi

    if [[ "${output}" != "Version ${EXPECTED_VERSION}" ]]; then
        fail "version mismatch: expected=<Version ${EXPECTED_VERSION}> actual=<${output}>"
        return 1
    fi

    printf 'PASS: exact version %s\n' "${output}"
}

test_compile_and_emit() {
    local output rc

    ensure_work_dir || return 1

    printf 'const message: string = "Hello, TypeScript!";\nconsole.log(message);\n' > "${WORK_DIR}/hello.ts"

    if output="$(cd "${WORK_DIR}" && tsc hello.ts 2>&1)"; then
        :
    else
        rc=$?
        fail "tsc hello.ts exited ${rc}: ${output}"
        return 1
    fi

    if [[ ! -f "${WORK_DIR}/hello.js" ]]; then
        fail "tsc did not emit hello.js"
        return 1
    fi

    if ! grep -Fq 'const message = "Hello, TypeScript!";' "${WORK_DIR}/hello.js"; then
        fail "emitted hello.js missing compiled declaration: $(cat "${WORK_DIR}/hello.js")"
        return 1
    fi

    if ! grep -Fq 'console.log(message);' "${WORK_DIR}/hello.js"; then
        fail "emitted hello.js missing console.log call: $(cat "${WORK_DIR}/hello.js")"
        return 1
    fi

    if grep -Fq ': string' "${WORK_DIR}/hello.js"; then
        fail "emitted hello.js still contains TypeScript type annotation: $(cat "${WORK_DIR}/hello.js")"
        return 1
    fi

    printf 'PASS: tsc compiled hello.ts into hello.js with expected JavaScript output\n'
}

test_type_checking() {
    local output rc

    ensure_work_dir || return 1

    printf 'const count: number = "not a number";\nconsole.log(count);\n' > "${WORK_DIR}/bad.ts"

    if output="$(cd "${WORK_DIR}" && tsc bad.ts 2>&1)"; then
        fail "tsc bad.ts unexpectedly succeeded: ${output}"
        return 1
    else
        rc=$?
    fi

    if [[ "${output}" != *"error TS2322"* ]]; then
        fail "tsc bad.ts did not report TS2322 (exit ${rc}): ${output}"
        return 1
    fi

    printf 'PASS: tsc rejected type mismatch with TS2322 and nonzero exit\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_compile_and_emit; then
        failures=$((failures + 1))
    fi
    if ! test_type_checking; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
