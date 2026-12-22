#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"
BINARY="curl"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

ensure_workdir() {
    if [[ -z "${WORK_DIR}" || ! -d "${WORK_DIR}" ]]; then
        if ! WORK_DIR="$(mktemp -d)"; then
            printf 'FAIL: unable to create temporary directory\n' >&2
            return 1
        fi
    fi
}

has_token() {
    local list="$1" wanted="$2" token

    for token in ${list}; do
        if [[ "${token}" == "${wanted}" ]]; then
            return 0
        fi
    done
    return 1
}

test_version() {
    local output rc version_line app_name app_version _rest

    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${BINARY}" >&2
        return 1
    fi

    if output="$("${BINARY}" --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: --version exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    version_line="${output%%$'\n'*}"
    read -r app_name app_version _rest <<< "${version_line}"

    if [[ "${app_name}" != "curl" ]]; then
        printf 'FAIL: unexpected version program name: %s\n' "${version_line}" >&2
        return 1
    fi

    if [[ "${app_version}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${app_version}" >&2
        return 1
    fi

    printf 'PASS: exact curl version: %s\n' "${app_version}"
}

test_capabilities() {
    local output rc version_line protocols_line features_line line
    local ca_bundle="/etc/pki/tls/certs/ca-bundle.crt"

    if output="$("${BINARY}" --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: --version exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    version_line="${output%%$'\n'*}"
    if [[ "${version_line}" != *"OpenSSL/"* ]]; then
        printf 'FAIL: --version does not report OpenSSL TLS backend: %s\n' \
            "${version_line}" >&2
        return 1
    fi

    protocols_line=""
    features_line=""
    while IFS= read -r line; do
        case "${line}" in
            Protocols:*) protocols_line="${line#Protocols:}" ;;
            Features:*) features_line="${line#Features:}" ;;
        esac
    done <<< "${output}"

    if ! has_token "${protocols_line}" "http"; then
        printf 'FAIL: HTTP protocol not reported: Protocols:%s\n' \
            "${protocols_line}" >&2
        return 1
    fi
    if ! has_token "${protocols_line}" "https"; then
        printf 'FAIL: HTTPS protocol not reported: Protocols:%s\n' \
            "${protocols_line}" >&2
        return 1
    fi
    if ! has_token "${features_line}" "SSL"; then
        printf 'FAIL: SSL feature not reported: Features:%s\n' \
            "${features_line}" >&2
        return 1
    fi

    if [[ ! -r "${ca_bundle}" || ! -s "${ca_bundle}" ]]; then
        printf 'FAIL: configured CA bundle is missing, unreadable, or empty: %s\n' \
            "${ca_bundle}" >&2
        return 1
    fi

    printf 'PASS: OpenSSL backend, HTTP/HTTPS protocols, SSL feature, and CA bundle present\n'
}

test_file_transfer_stdout() {
    local rc expected input_file output_file err_file
    local expected_bytes actual_bytes actual_content

    if ! ensure_workdir; then
        return 1
    fi

    expected="curl-${EXPECTED_VERSION}-file-transfer-check"
    input_file="${WORK_DIR}/input.txt"
    output_file="${WORK_DIR}/stdout.bin"
    err_file="${WORK_DIR}/stderr.txt"
    printf '%s' "${expected}" > "${input_file}"

    if "${BINARY}" -sS --max-time 10 \
        "file://${input_file}" >"${output_file}" 2>"${err_file}"; then
        :
    else
        rc=$?
        printf 'FAIL: file:// transfer to stdout exited %s: %s\n' \
            "${rc}" "$(<"${err_file}")" >&2
        return 1
    fi

    if [[ ! -f "${output_file}" ]]; then
        printf 'FAIL: stdout capture file was not created: %s\n' \
            "${output_file}" >&2
        return 1
    fi

    expected_bytes="$(wc -c < "${input_file}")"
    actual_bytes="$(wc -c < "${output_file}")"
    if [[ "${actual_bytes}" -ne "${expected_bytes}" ]]; then
        printf 'FAIL: file:// stdout byte count mismatch: expected=<%s> actual=<%s>\n' \
            "${expected_bytes}" "${actual_bytes}" >&2
        return 1
    fi

    actual_content="$(<"${output_file}")"
    if [[ "${actual_content}" != "${expected}" ]]; then
        printf 'FAIL: file:// stdout content mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${actual_content}" >&2
        return 1
    fi

    printf 'PASS: file:// transfer returns exact content on stdout\n'
}

test_file_transfer_output() {
    local rc expected input_file target_file err_file
    local expected_bytes actual_bytes actual_content

    if ! ensure_workdir; then
        return 1
    fi

    expected="curl-${EXPECTED_VERSION}-output-check"
    input_file="${WORK_DIR}/input.txt"
    target_file="${WORK_DIR}/output.txt"
    err_file="${WORK_DIR}/stderr-output.txt"
    printf '%s' "${expected}" > "${input_file}"

    if "${BINARY}" -sS --max-time 10 --output "${target_file}" \
        "file://${input_file}" >/dev/null 2>"${err_file}"; then
        :
    else
        rc=$?
        printf 'FAIL: file:// transfer to file exited %s: %s\n' \
            "${rc}" "$(<"${err_file}")" >&2
        return 1
    fi

    if [[ ! -f "${target_file}" ]]; then
        printf 'FAIL: output file was not created: %s\n' "${target_file}" >&2
        return 1
    fi

    expected_bytes="$(wc -c < "${input_file}")"
    actual_bytes="$(wc -c < "${target_file}")"
    if [[ "${actual_bytes}" -ne "${expected_bytes}" ]]; then
        printf 'FAIL: output file byte count mismatch: expected=<%s> actual=<%s>\n' \
            "${expected_bytes}" "${actual_bytes}" >&2
        return 1
    fi

    actual_content="$(<"${target_file}")"
    if [[ "${actual_content}" != "${expected}" ]]; then
        printf 'FAIL: output file content mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${actual_content}" >&2
        return 1
    fi

    printf 'PASS: file:// transfer writes exact content to output file\n'
}

test_missing_file_failure() {
    local rc missing_file out_file err_file err_content

    if ! ensure_workdir; then
        return 1
    fi

    missing_file="${WORK_DIR}/missing-file.txt"
    out_file="${WORK_DIR}/missing-out.bin"
    err_file="${WORK_DIR}/missing-err.txt"

    if "${BINARY}" -sS --max-time 10 \
        "file://${missing_file}" >"${out_file}" 2>"${err_file}"; then
        printf 'FAIL: transfer of nonexistent file unexpectedly succeeded\n' >&2
        return 1
    else
        rc=$?
    fi

    if [[ "${rc}" -eq 0 ]]; then
        printf 'FAIL: nonexistent file transfer returned zero exit status\n' >&2
        return 1
    fi

    err_content="$(<"${err_file}")"
    if [[ -z "${err_content}" ]]; then
        printf 'FAIL: nonexistent file transfer produced no error diagnostic\n' >&2
        return 1
    fi

    printf 'PASS: nonexistent file transfer fails with nonzero exit and diagnostic\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_capabilities; then
        failures=$((failures + 1))
    fi
    if ! test_file_transfer_stdout; then
        failures=$((failures + 1))
    fi
    if ! test_file_transfer_output; then
        failures=$((failures + 1))
    fi
    if ! test_missing_file_failure; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
