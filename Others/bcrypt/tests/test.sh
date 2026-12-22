#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"
PYTHON_BIN="python3"

test_version() {
    local output rc

    if ! command -v "${PYTHON_BIN}" >/dev/null 2>&1; then
        printf 'FAIL: python3 not found\n' >&2
        return 1
    fi

    if output="$("${PYTHON_BIN}" -c 'import bcrypt; print(bcrypt.__version__)' 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: bcrypt version query exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: bcrypt reports exact version %s\n' "${output}"
}

test_hash_and_check() {
    local output rc

    if output="$("${PYTHON_BIN}" -c '
import bcrypt

password = b"correct horse battery staple"
salt = bcrypt.gensalt(rounds=4)
hashed = bcrypt.hashpw(password, salt)
assert hashed.startswith(b"$2b$04$"), hashed
assert len(hashed) == 60, len(hashed)
assert bcrypt.checkpw(password, hashed) is True
assert bcrypt.checkpw(b"wrong password", hashed) is False
print(hashed.decode())
' 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: bcrypt hash/check failed (exit %s): %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ -z "${output}" ]]; then
        printf 'FAIL: bcrypt hash/check produced no hash output\n' >&2
        return 1
    fi

    printf 'PASS: bcrypt hashpw/checkpw verified password match and mismatch\n'
}

test_kdf() {
    local output rc

    if output="$("${PYTHON_BIN}" -c '
import bcrypt

key = bcrypt.kdf(password=b"password", salt=b"salt", desired_key_bytes=32, rounds=100)
assert isinstance(key, bytes), type(key)
assert len(key) == 32, len(key)
key2 = bcrypt.kdf(password=b"password", salt=b"salt", desired_key_bytes=32, rounds=100)
assert key == key2
print(key.hex())
' 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: bcrypt kdf failed (exit %s): %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ${#output} -ne 64 || ! "${output}" =~ ^[0-9a-f]+$ ]]; then
        printf 'FAIL: unexpected kdf output: %s\n' "${output}" >&2
        return 1
    fi

    printf 'PASS: bcrypt kdf derived deterministic 32-byte key\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_hash_and_check; then
        failures=$((failures + 1))
    fi
    if ! test_kdf; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
