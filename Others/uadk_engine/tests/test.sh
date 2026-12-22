#!/bin/bash
# KunpengTest: version-evidence=upstream
#
# uadk_engine 1.9 is built from upstream source and only its OpenSSL 3 provider
# module and configuration file are installed into the runtime image. The
# provider does not expose a version query (provider get_params is empty), so
# there is no runtime version output to compare with EXPECTED_VERSION. Version
# provenance is verified against the pinned upstream release tag v1.9, and this
# script performs real functional assertions on the installed provider.

set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

PROVIDER="/usr/lib64/ossl-modules/uadk_provider.so"
CONF="/etc/uadk_engine/uadk_provider.cnf"
PROVIDER_NAME="uadk_provider"
# Hardware offload is unavailable in the container, so algorithm fetches made
# through the loaded provider fall back to its internal default provider. Do
# not force a provider=uadk_provider property query, which would only match an
# active UADK hardware device.

test_provider_algorithm_lists() {
    local digest_output cipher_output line found_digest=0 found_cipher=0

    if [[ ! -f "${PROVIDER}" ]]; then
        printf 'FAIL: provider module missing: %s\n' "${PROVIDER}" >&2
        return 1
    fi
    if [[ ! -f "${CONF}" ]]; then
        printf 'FAIL: provider config missing: %s\n' "${CONF}" >&2
        return 1
    fi

    if ! digest_output="$(OPENSSL_CONF="${CONF}" openssl list -digest-algorithms 2>&1)"; then
        printf 'FAIL: listing digest algorithms failed:\n%s\n' "${digest_output}" >&2
        return 1
    fi

    while IFS= read -r line; do
        if [[ "${line}" == *"MD5"* && "${line}" == *"${PROVIDER_NAME}"* ]]; then
            found_digest=1
            break
        fi
    done <<< "${digest_output}"

    if [[ "${found_digest}" -ne 1 ]]; then
        printf 'FAIL: MD5 is not exposed by %s in digest algorithm list:\n%s\n' \
            "${PROVIDER_NAME}" "${digest_output}" >&2
        return 1
    fi

    if ! cipher_output="$(OPENSSL_CONF="${CONF}" openssl list -cipher-algorithms 2>&1)"; then
        printf 'FAIL: listing cipher algorithms failed:\n%s\n' "${cipher_output}" >&2
        return 1
    fi

    while IFS= read -r line; do
        if [[ "${line}" == *"AES-128-CBC"* && "${line}" == *"${PROVIDER_NAME}"* ]]; then
            found_cipher=1
            break
        fi
    done <<< "${cipher_output}"

    if [[ "${found_cipher}" -ne 1 ]]; then
        printf 'FAIL: AES-128-CBC is not exposed by %s in cipher algorithm list:\n%s\n' \
            "${PROVIDER_NAME}" "${cipher_output}" >&2
        return 1
    fi

    printf 'PASS: uadk_provider exposes MD5 digest and AES-128-CBC cipher algorithms\n'
}

test_md5_known_vector() {
    local input="uadk-engine-test-vector"
    local expected="f7f8eb9442630c28cc018ec5ad0d1c0f"
    local output actual rc

    if output="$(printf '%s' "${input}" | OPENSSL_CONF=/dev/null openssl dgst \
            -provider "${PROVIDER}" -md5 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: openssl dgst via uadk_provider exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    actual="${output##* }"
    actual="${actual,,}"

    if [[ "${actual}" != "${expected}" ]]; then
        printf 'FAIL: MD5 digest mismatch on uadk_provider path: expected=<%s> actual=<%s> raw=<%s>\n' \
            "${expected}" "${actual}" "${output}" >&2
        return 1
    fi

    printf 'PASS: MD5 digest selected from uadk_provider matches known vector: %s\n' \
        "${actual}"
}

test_aes_128_cbc_known_vector() {
    local key="2b7e151628aed2a6abf7158809cf4f3c"
    local iv="000102030405060708090a0b0c0d0e0f"
    local plaintext
    local expected_plaintext
    local ciphertext_b64="dkmrrIEZskbO6Y6bEukZfQ=="
    local output actual rc

    plaintext="$(printf '\x6b\xc1\xbe\xe2\x2e\x40\x9f\x96\xe9\x3d\x7e\x11\x73\x93\x17\x2a')"
    expected_plaintext="${plaintext}"

    if output="$(printf '%s' "${plaintext}" | OPENSSL_CONF=/dev/null openssl enc -aes-128-cbc \
            -provider "${PROVIDER}" \
            -K "${key}" -iv "${iv}" -nosalt -nopad -a -A 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: AES-128-CBC encrypt via uadk_provider exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    actual="${output//$'\n'/}"
    if [[ "${actual}" != "${ciphertext_b64}" ]]; then
        printf 'FAIL: AES-128-CBC ciphertext mismatch: expected=<%s> actual=<%s> raw=<%s>\n' \
            "${ciphertext_b64}" "${actual}" "${output}" >&2
        return 1
    fi

    if output="$(printf '%s' "${ciphertext_b64}" | OPENSSL_CONF=/dev/null openssl enc -d -aes-128-cbc \
            -provider "${PROVIDER}" \
            -K "${key}" -iv "${iv}" -nosalt -nopad -a -A 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: AES-128-CBC decrypt via uadk_provider exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${expected_plaintext}" ]]; then
        printf 'FAIL: AES-128-CBC plaintext mismatch: expected_b64=<dkmrrIEZskbO6Y6bEukZfQ==-decrypt> actual=<%s>\n' \
            "${output}" >&2
        return 1
    fi

    printf 'PASS: AES-128-CBC encrypt/decrypt selected from uadk_provider matches known vector\n'
}

main() {
    local failures=0

    if ! test_provider_algorithm_lists; then
        failures=$((failures + 1))
    fi
    if ! test_md5_known_vector; then
        failures=$((failures + 1))
    fi
    if ! test_aes_128_cbc_known_vector; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
