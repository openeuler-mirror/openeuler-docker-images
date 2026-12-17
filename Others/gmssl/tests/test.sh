#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WORKDIR=""

cleanup() {
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
        WORKDIR=""
    fi
}
trap cleanup EXIT

fail() {
    printf 'FAIL: %s\n' "$*" >&2
}

test_version() {
    local output
    if ! output="$(gmssl version 2>&1)"; then
        fail "gmssl version failed: ${output}"
        return 1
    fi
    if [ "${output}" != "GmSSL ${EXPECTED_VERSION}" ]; then
        fail "version mismatch: expected=<GmSSL ${EXPECTED_VERSION}> actual=<${output}>"
        return 1
    fi
    printf 'PASS: gmssl reports version %s\n' "${output}"
}

test_artifacts() {
    if [ ! -e /usr/local/lib/libgmssl.so ]; then
        fail "shared library missing: /usr/local/lib/libgmssl.so"
        return 1
    fi
    if [ ! -f /usr/local/include/gmssl/version.h ]; then
        fail "header missing: /usr/local/include/gmssl/version.h"
        return 1
    fi
    if [ ! -f /usr/local/share/licenses/gmssl/LICENSE ]; then
        fail "license missing: /usr/local/share/licenses/gmssl/LICENSE"
        return 1
    fi
    printf 'PASS: library, headers and license installed\n'
}

test_sm3() {
    local output expected="66c7f0f462eeedd9d1f2d46bdc10e4e24167c4875cf2f7a2297da02b8f4ba8e0"
    if ! output="$(gmssl sm3 -in_str abc 2>&1)"; then
        fail "gmssl sm3 failed: ${output}"
        return 1
    fi
    if [ "${output}" != "${expected}" ]; then
        fail "SM3(abc) mismatch: expected=<${expected}> actual=<${output}>"
        return 1
    fi
    printf 'PASS: SM3 digest of abc matches the standard test vector\n'
}

test_sm4_cbc_roundtrip() {
    local key="11223344556677881122334455667788"
    local iv="11223344556677881122334455667788"
    local recovered
    printf 'hello gmssl' > "${WORKDIR}/plain.txt"
    if ! gmssl sm4_cbc -encrypt -key "${key}" -iv "${iv}" \
        -in "${WORKDIR}/plain.txt" -out "${WORKDIR}/cipher.bin"; then
        fail "gmssl sm4_cbc encryption failed"
        return 1
    fi
    if ! gmssl sm4_cbc -decrypt -key "${key}" -iv "${iv}" \
        -in "${WORKDIR}/cipher.bin" -out "${WORKDIR}/recovered.txt"; then
        fail "gmssl sm4_cbc decryption failed"
        return 1
    fi
    recovered="$(cat "${WORKDIR}/recovered.txt")"
    if [ "${recovered}" != "hello gmssl" ]; then
        fail "SM4-CBC round-trip mismatch: <${recovered}>"
        return 1
    fi
    printf 'PASS: SM4-CBC encrypt/decrypt round-trip\n'
}

main() {
    local failures=0
    WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/gmssl-test.XXXXXX")"

    test_version || failures=$((failures + 1))
    test_artifacts || failures=$((failures + 1))
    test_sm3 || failures=$((failures + 1))
    test_sm4_cbc_roundtrip || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"
