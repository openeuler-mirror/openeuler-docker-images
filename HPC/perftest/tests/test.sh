#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

CORE_BINARIES=(
    ib_send_bw
    ib_send_lat
    ib_write_bw
    ib_write_lat
    ib_read_bw
    ib_read_lat
    ib_atomic_bw
    ib_atomic_lat
)
MISSING_DEVICE="oe_perftest_no_such_device"

expected_binary_version() {
    case "${EXPECTED_VERSION}" in
        26.10.10)
            printf '%s' "6.31"
            ;;
        *)
            printf '%s' "${EXPECTED_VERSION}"
            ;;
    esac
}

capture_command() {
    local output rc

    if output="$("$@" 2>&1)"; then
        rc=0
    else
        rc=$?
    fi

    printf '%s\n' "${output}"
    return "${rc}"
}

test_binaries_present() {
    local bin

    for bin in "${CORE_BINARIES[@]}"; do
        if ! command -v "${bin}" >/dev/null 2>&1; then
            printf 'FAIL: binary not found on PATH: %s\n' "${bin}" >&2
            return 1
        fi
    done

    printf 'PASS: core perftest binaries are installed\n'
}

test_version() {
    local bin output rc expected

    expected="$(expected_binary_version)"

    for bin in "${CORE_BINARIES[@]}"; do
        if output="$(capture_command "${bin}" --version)"; then
            rc=0
        else
            rc=$?
        fi

        if (( rc != 1 )); then
            printf 'FAIL: %s --version exited %s (expected 1): %s\n' \
                "${bin}" "${rc}" "${output}" >&2
            return 1
        fi

        if [[ "${output}" != "Version: ${expected}" ]]; then
            printf 'FAIL: %s version mismatch: expected=<Version: %s> actual=<%s>\n' \
                "${bin}" "${expected}" "${output}" >&2
            return 1
        fi

        printf 'PASS: %s reports exact version: %s\n' "${bin}" "${output}"
    done
}

test_help() {
    local output rc

    if output="$(capture_command ib_send_bw --help)"; then
        rc=0
    else
        rc=$?
    fi

    if (( rc != 1 )); then
        printf 'FAIL: ib_send_bw --help exited %s (expected 1): %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "Usage:"$'\n'* ]]; then
        printf 'FAIL: ib_send_bw --help does not start with Usage: <%s>\n' \
            "${output}" >&2
        return 1
    fi

    if [[ "${output}" != *"--version"* ]]; then
        printf 'FAIL: ib_send_bw --help is missing the --version option\n' >&2
        return 1
    fi

    printf 'PASS: ib_send_bw --help prints usage\n'
}

test_missing_device_error_path() {
    local output rc

    if output="$(capture_command ib_send_bw -d "${MISSING_DEVICE}")"; then
        rc=0
    else
        rc=$?
    fi

    if (( rc != 1 )); then
        printf 'FAIL: ib_send_bw with a missing device exited %s (expected 1): %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != *"Unable to find the Infiniband/RoCE device"* ]]; then
        printf 'FAIL: missing-device output lacks device lookup error: %s\n' \
            "${output}" >&2
        return 1
    fi

    if [[ "${output}" != *"Did not detect devices"* && \
          "${output}" != *"IB device ${MISSING_DEVICE} not found"* ]]; then
        printf 'FAIL: unexpected missing-device diagnostic: %s\n' \
            "${output}" >&2
        return 1
    fi

    printf 'PASS: ib_send_bw handles missing RDMA device cleanly\n'
}

main() {
    local failures=0

    if ! test_binaries_present; then
        failures=$((failures + 1))
    fi
    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_help; then
        failures=$((failures + 1))
    fi
    if ! test_missing_device_error_path; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
