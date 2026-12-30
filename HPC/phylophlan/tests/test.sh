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

test_version() {
    local output rc version_re

    if ! command -v phylophlan >/dev/null 2>&1; then
        printf 'FAIL: binary not found: phylophlan\n' >&2
        return 1
    fi

    if output="$(phylophlan --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: phylophlan --version exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    version_re='^PhyloPhlAn version ([^[:space:]]+) \([^)]*\)$'
    if [[ ! "${output}" =~ ${version_re} ]]; then
        printf 'FAIL: unexpected version output format: <%s>\n' "${output}" >&2
        return 1
    fi

    if [[ "${BASH_REMATCH[1]}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${BASH_REMATCH[1]}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${output}"
}

test_patristic_distances() {
    local output rc tree dist

    WORK_DIR="$(mktemp -d)" || {
        printf 'FAIL: cannot create temporary directory\n' >&2
        return 1
    }
    tree="${WORK_DIR}/tree.nwk"
    dist="${WORK_DIR}/dist.tsv"

    printf '((A:1,B:2):3,C:4);\n' > "${tree}" || {
        printf 'FAIL: cannot write input tree\n' >&2
        return 1
    }

    if output="$(phylophlan_patristic_distances -i "${tree}" -o "${dist}" --nproc 1 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: phylophlan_patristic_distances exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -s "${dist}" ]]; then
        printf 'FAIL: distance matrix was not created: %s\n' "${dist}" >&2
        return 1
    fi

    if ! grep -qxE $'\tA\tB\tC' "${dist}"; then
        printf 'FAIL: unexpected distance matrix header:\n' >&2
        cat "${dist}" >&2
        return 1
    fi

    if ! grep -qxE $'A\t0(\\.0+)?\t3(\\.0+)?\t8(\\.0+)?' "${dist}"; then
        printf 'FAIL: unexpected row A in distance matrix:\n' >&2
        cat "${dist}" >&2
        return 1
    fi

    if ! grep -qxE $'B\t3(\\.0+)?\t0(\\.0+)?\t9(\\.0+)?' "${dist}"; then
        printf 'FAIL: unexpected row B in distance matrix:\n' >&2
        cat "${dist}" >&2
        return 1
    fi

    if ! grep -qxE $'C\t8(\\.0+)?\t9(\\.0+)?\t0(\\.0+)?' "${dist}"; then
        printf 'FAIL: unexpected row C in distance matrix:\n' >&2
        cat "${dist}" >&2
        return 1
    fi

    if [[ "$(grep -c '' "${dist}")" -ne 4 ]]; then
        printf 'FAIL: distance matrix should have 4 lines:\n' >&2
        cat "${dist}" >&2
        return 1
    fi

    printf 'PASS: patristic distance matrix computed correctly\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_patristic_distances; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
