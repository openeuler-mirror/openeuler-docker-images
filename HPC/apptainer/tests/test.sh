#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="apptainer"

if ! WORKDIR="$(mktemp -d /tmp/apptainer-test.XXXXXX)"; then
    printf 'FAIL: cannot create temporary work directory\n' >&2
    exit 1
fi
trap 'rm -rf "${WORKDIR}"' EXIT

test_version() {
    local output rc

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

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${output}"
}

test_sif_roundtrip() {
    local sif="${WORKDIR}/roundtrip.sif"
    local payload="${WORKDIR}/payload.txt"
    local payload_text="apptainer-sif-roundtrip-${EXPECTED_VERSION}"
    local output list_out dump_out rc

    if ! printf '%s' "${payload_text}" > "${payload}"; then
        printf 'FAIL: cannot write payload file: %s\n' "${payload}" >&2
        return 1
    fi

    if output="$("${BINARY}" sif new "${sif}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: sif new exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if output="$("${BINARY}" sif add "${sif}" "${payload}" --datatype 7 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: sif add exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if list_out="$("${BINARY}" sif list "${sif}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: sif list exited %s: %s\n' "${rc}" "${list_out}" >&2
        return 1
    fi

    if ! grep -Eq '^1[[:space:]]' <<<"${list_out}"; then
        printf 'FAIL: sif list did not report data object id 1:\n%s\n' \
            "${list_out}" >&2
        return 1
    fi

    if dump_out="$("${BINARY}" sif dump 1 "${sif}" 2>"${WORKDIR}/dump.err")"; then
        :
    else
        rc=$?
        printf 'FAIL: sif dump exited %s: %s\n' \
            "${rc}" "$(cat "${WORKDIR}/dump.err")" >&2
        return 1
    fi

    if [[ "${dump_out}" != "${payload_text}" ]]; then
        printf 'FAIL: sif dump roundtrip mismatch: expected=<%s> actual=<%s>\n' \
            "${payload_text}" "${dump_out}" >&2
        return 1
    fi

    printf 'PASS: sif new/add/list/dump roundtrip: %s\n' "${dump_out}"
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_sif_roundtrip; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
