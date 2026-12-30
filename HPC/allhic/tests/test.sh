#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="allhic"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local output rc

    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${BINARY}" >&2
        return 1
    fi

    if output="$("${BINARY}" --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: allhic --version exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "allhic version ${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<allhic version %s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${output}"
}

test_optimize_simulation() {
    local output rc tourfile

    WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/allhic-test.XXXXXX")"
    cp /opt/allhic/tests/simulation/* "${WORK_DIR}/"

    if output="$(cd "${WORK_DIR}" && "${BINARY}" optimize test.ids test.clm --skipGA 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: allhic optimize exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    case "${output}" in
        *Success*) ;;
        *)
            printf 'FAIL: allhic optimize did not report Success: %s\n' "${output}" >&2
            return 1
            ;;
    esac

    case "${output}" in
        *">FINAL"*) ;;
        *)
            printf 'FAIL: allhic optimize did not print FINAL tour section: %s\n' "${output}" >&2
            return 1
            ;;
    esac

    tourfile="${WORK_DIR}/test.tour"
    if [[ ! -s "${tourfile}" ]]; then
        printf 'FAIL: allhic optimize did not produce non-empty %s\n' "${tourfile}" >&2
        return 1
    fi

    if ! grep -q '^>INIT$' "${tourfile}"; then
        printf 'FAIL: %s is missing INIT tour section\n' "${tourfile}" >&2
        return 1
    fi

    printf 'PASS: allhic optimize produced INIT tour history and printed FINAL tour\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_optimize_simulation; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
