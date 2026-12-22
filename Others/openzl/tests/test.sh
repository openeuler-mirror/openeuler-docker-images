#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

ZLI_BIN="zli"
WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/openzl-test.XXXXXX")"
trap 'rm -rf "${WORKDIR}"' EXIT

test_version() {
    local output rc

    if ! command -v "${ZLI_BIN}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found in PATH: %s\n' "${ZLI_BIN}" >&2
        return 1
    fi

    if output="$("${ZLI_BIN}" --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: "%s --version" exited %s: %s\n' \
            "${ZLI_BIN}" "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "Demo CLI for OpenZL. Version ${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<Demo CLI for OpenZL. Version %s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${EXPECTED_VERSION}"
}

test_list_profiles() {
    local output rc line found=0
    local serial_re='^[[:space:]]*-\|[[:space:]]*serial[[:space:]]*=[[:space:]]*Serial data \(aka raw bytes\)[[:space:]]*$'

    if output="$("${ZLI_BIN}" list-profiles 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: "%s list-profiles" exited %s: %s\n' \
            "${ZLI_BIN}" "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != *"Available profiles:"* ]]; then
        printf 'FAIL: list-profiles output missing header:\n%s\n' \
            "${output}" >&2
        return 1
    fi

    while IFS= read -r line; do
        if [[ "${line}" =~ ${serial_re} ]]; then
            found=1
            break
        fi
    done <<< "${output}"

    if (( found == 0 )); then
        printf 'FAIL: list-profiles missing serial profile line:\n%s\n' \
            "${output}" >&2
        return 1
    fi

    printf 'PASS: list-profiles reports built-in serial profile\n'
}

test_serial_roundtrip() {
    local input="${WORKDIR}/serial-input.bin"
    local compressed="${WORKDIR}/serial.zl"
    local restored="${WORKDIR}/serial.restored"
    local output rc input_hash restored_hash i

    for ((i = 1; i <= 64; i++)); do
        printf 'openzl-roundtrip-record-%04d\n' "${i}"
    done > "${input}"

    if output="$("${ZLI_BIN}" compress "${input}" --profile serial -o "${compressed}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: serial compress exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -s "${compressed}" ]]; then
        printf 'FAIL: serial compressed output missing or empty: %s\n' "${compressed}" >&2
        return 1
    fi

    if output="$("${ZLI_BIN}" decompress "${compressed}" -o "${restored}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: serial decompress exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -f "${restored}" ]]; then
        printf 'FAIL: serial decompressed output missing: %s\n' "${restored}" >&2
        return 1
    fi

    input_hash="$(sha256sum "${input}" | cut -d' ' -f1)"
    restored_hash="$(sha256sum "${restored}" | cut -d' ' -f1)"
    if [[ "${input_hash}" != "${restored_hash}" ]]; then
        printf 'FAIL: serial roundtrip content differs: input=%s restored=%s\n' \
            "${input_hash}" "${restored_hash}" >&2
        return 1
    fi

    printf 'PASS: serial profile compress/decompress roundtrip\n'
}

test_zstd_roundtrip() {
    local input="${WORKDIR}/zstd-input.bin"
    local compressed="${WORKDIR}/zstd.zl"
    local restored="${WORKDIR}/zstd.restored"
    local output rc input_size compressed_size input_hash restored_hash i

    for ((i = 1; i <= 4096; i++)); do
        printf 'openzl-zstd-compression-record-%04d-aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa\n' "${i}"
    done > "${input}"

    if output="$("${ZLI_BIN}" compress "${input}" --profile zstd -o "${compressed}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: compress with profile zstd exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -s "${compressed}" ]]; then
        printf 'FAIL: zstd compressed output missing or empty: %s\n' "${compressed}" >&2
        return 1
    fi

    input_size="$(wc -c < "${input}")"
    compressed_size="$(wc -c < "${compressed}")"
    if (( compressed_size * 2 >= input_size )); then
        printf 'FAIL: zstd profile did not meaningfully compress repetitive input: input=%s compressed=%s\n' \
            "${input_size}" "${compressed_size}" >&2
        return 1
    fi

    if output="$("${ZLI_BIN}" decompress "${compressed}" -o "${restored}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: decompress of zstd profile output exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -f "${restored}" ]]; then
        printf 'FAIL: zstd decompressed output missing: %s\n' "${restored}" >&2
        return 1
    fi

    input_hash="$(sha256sum "${input}" | cut -d' ' -f1)"
    restored_hash="$(sha256sum "${restored}" | cut -d' ' -f1)"
    if [[ "${input_hash}" != "${restored_hash}" ]]; then
        printf 'FAIL: zstd roundtrip content differs: input=%s restored=%s\n' \
            "${input_hash}" "${restored_hash}" >&2
        return 1
    fi

    printf 'PASS: zstd profile compress/decompress roundtrip (input=%s compressed=%s)\n' \
        "${input_size}" "${compressed_size}"
}

test_decompress_corrupt_input_fails() {
    local corrupt="${WORKDIR}/corrupt.zl"
    local output_path="${WORKDIR}/corrupt.out"
    local output rc

    printf 'this is not a valid openzl compressed stream\n' > "${corrupt}"

    if output="$("${ZLI_BIN}" decompress "${corrupt}" -o "${output_path}" 2>&1)"; then
        rc=0
    else
        rc=$?
    fi

    if (( rc == 0 )); then
        printf 'FAIL: decompress accepted corrupt input: %s\n' "${output}" >&2
        return 1
    fi

    printf 'PASS: decompress rejects corrupt input (exit %s)\n' "${rc}"
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_list_profiles; then
        failures=$((failures + 1))
    fi
    if ! test_serial_roundtrip; then
        failures=$((failures + 1))
    fi
    if ! test_zstd_roundtrip; then
        failures=$((failures + 1))
    fi
    if ! test_decompress_corrupt_input_fails; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
