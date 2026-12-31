#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="openssl"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local output rc first second

    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${BINARY}" >&2
        return 1
    fi

    if output="$("${BINARY}" version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: version command exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    read -r first second _ <<< "${output}"
    if [[ "${first}" != "OpenSSL" || "${second}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<OpenSSL %s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    if [[ ! "${output}" =~ \(Library:\ OpenSSL\ ([^[:space:]]+)\  ]]; then
        printf 'FAIL: unexpected version output format: %s\n' "${output}" >&2
        return 1
    fi
    if [[ "${BASH_REMATCH[1]}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: library version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${BASH_REMATCH[1]}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${output}"
}

test_digest() {
    local output rc hex expected="6ddfbd8bfad97f29d81ee5d257013f3b0e71d29759085ddcc714efd64de5acdd"

    if output="$(printf 'OpenSSL' | "${BINARY}" dgst -sha256 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: dgst exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    hex="${output##*= }"
    if [[ "${hex}" != "${expected}" ]]; then
        printf 'FAIL: sha256 mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${hex}" >&2
        return 1
    fi

    printf 'PASS: sha256 digest of known input matches: %s\n' "${hex}"
}

test_symmetric_roundtrip() {
    local output rc plain="${WORK_DIR}/plain.txt" cipher="${WORK_DIR}/cipher.bin" decrypted="${WORK_DIR}/decrypted.txt"
    local pass="openssl-test-pass" plain_sum decrypted_sum

    printf 'OpenSSL symmetric roundtrip payload\n' > "${plain}"

    if output="$("${BINARY}" enc -aes-256-cbc -pbkdf2 -salt -pass "pass:${pass}" -in "${plain}" -out "${cipher}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: enc encrypt exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -s "${cipher}" ]]; then
        printf 'FAIL: encrypted output is empty or missing: %s\n' "${cipher}" >&2
        return 1
    fi

    if output="$("${BINARY}" enc -d -aes-256-cbc -pbkdf2 -pass "pass:${pass}" -in "${cipher}" -out "${decrypted}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: enc decrypt exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -s "${decrypted}" ]]; then
        printf 'FAIL: decrypted output is empty or missing: %s\n' "${decrypted}" >&2
        return 1
    fi

    plain_sum="$(sha256sum "${plain}" 2>/dev/null)" || plain_sum=""
    decrypted_sum="$(sha256sum "${decrypted}" 2>/dev/null)" || decrypted_sum=""
    plain_sum="${plain_sum%% *}"
    decrypted_sum="${decrypted_sum%% *}"

    if [[ -z "${plain_sum}" || "${plain_sum}" != "${decrypted_sum}" ]]; then
        printf 'FAIL: decrypted data does not match original plaintext\n' >&2
        return 1
    fi

    printf 'PASS: aes-256-cbc encrypt/decrypt roundtrip preserved plaintext\n'
}

test_sign_verify() {
    local output rc key="${WORK_DIR}/private.pem" pub="${WORK_DIR}/public.pem"
    local msg="${WORK_DIR}/message.txt" sig="${WORK_DIR}/signature.bin"

    printf 'OpenSSL sign and verify payload\n' > "${msg}"

    if output="$("${BINARY}" genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:2048 -out "${key}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: genpkey exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -s "${key}" ]]; then
        printf 'FAIL: generated private key is empty or missing: %s\n' "${key}" >&2
        return 1
    fi

    if output="$("${BINARY}" pkey -in "${key}" -pubout -out "${pub}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: pkey pubout exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if output="$("${BINARY}" dgst -sha256 -sign "${key}" -out "${sig}" "${msg}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: dgst sign exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if output="$("${BINARY}" dgst -sha256 -verify "${pub}" -signature "${sig}" "${msg}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: dgst verify exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "Verified OK" ]]; then
        printf 'FAIL: signature verification output mismatch: expected=<Verified OK> actual=<%s>\n' \
            "${output}" >&2
        return 1
    fi

    printf 'PASS: RSA key generation, SHA-256 signing and verification succeeded\n'
}

test_random() {
    local output rc

    if output="$("${BINARY}" rand -hex 16 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: rand exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! "${output}" =~ ^[0-9a-f]{32}$ ]]; then
        printf 'FAIL: rand -hex 16 did not produce 32 hex chars: <%s>\n' "${output}" >&2
        return 1
    fi

    printf 'PASS: rand generated 16 random bytes (32 hex chars)\n'
}

main() {
    local failures=0

    WORK_DIR="$(mktemp -d)" || {
        printf 'FAIL: cannot create temporary directory\n' >&2
        return 1
    }

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_digest; then
        failures=$((failures + 1))
    fi
    if ! test_symmetric_roundtrip; then
        failures=$((failures + 1))
    fi
    if ! test_sign_verify; then
        failures=$((failures + 1))
    fi
    if ! test_random; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
