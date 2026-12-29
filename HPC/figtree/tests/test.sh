#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="figtree"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local output rc actual

    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found on PATH: %s\n' "${BINARY}" >&2
        return 1
    fi

    if output="$("${BINARY}" -help 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: figtree -help exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" =~ FigTree[[:space:]]+v([^,]+), ]]; then
        actual="${BASH_REMATCH[1]}"
    else
        printf 'FAIL: could not parse FigTree version from output:\n%s\n' \
            "${output}" >&2
        return 1
    fi

    if [[ "${actual}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${actual}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${actual}"
}

test_export_png() {
    local tree_file output_file output rc hex

    WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/figtree-test.XXXXXX")"
    tree_file="${WORK_DIR}/input.tree"
    output_file="${WORK_DIR}/out.png"

    printf '((A:0.1,B:0.2):0.3,C:0.4);\n' > "${tree_file}"

    if output="$("${BINARY}" -graphic PNG -width 320 -height 240 \
            "${tree_file}" "${output_file}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: PNG export exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -s "${output_file}" ]]; then
        printf 'FAIL: PNG export produced no output file: %s\n' \
            "${output_file}" >&2
        return 1
    fi

    hex="$(head -c 8 "${output_file}" | od -An -tx1 | tr -d ' \n')"
    if [[ "${hex}" != "89504e470d0a1a0a" ]]; then
        printf 'FAIL: exported file is not a valid PNG (magic=%s)\n' \
            "${hex}" >&2
        return 1
    fi

    printf 'PASS: exported valid PNG from NEWICK tree input\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_export_png; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
