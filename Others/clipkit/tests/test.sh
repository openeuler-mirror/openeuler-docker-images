#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="clipkit"
WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/clipkit-test.XXXXXX")"
trap 'rm -rf "${WORKDIR}"' EXIT

INPUT="${WORKDIR}/simple.fa"
OUTPUT="${WORKDIR}/simple.fa.clipkit"

write_input() {
    cat > "${INPUT}" <<'FASTA'
>1
A-GTAT
>2
A-G-AT
>3
A-G-TA
>4
AGA-T-
>5
ACa-T-
FASTA
}

test_version() {
    local output rc

    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found in PATH: %s\n' "${BINARY}" >&2
        return 1
    fi

    if output="$("${BINARY}" --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: "%s --version" exited %s: %s\n' \
            "${BINARY}" "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "clipkit ${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<clipkit %s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${output}"
}

test_core_function() {
    local output rc actual expected

    write_input

    if output="$("${BINARY}" "${INPUT}" -o "${OUTPUT}" -m gappy -g 0.2 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: gappy trimming exited %s:\n%s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -f "${OUTPUT}" ]]; then
        printf 'FAIL: trimmed output file was not created: %s\n' "${OUTPUT}" >&2
        printf 'clipkit output:\n%s\n' "${output}" >&2
        return 1
    fi

    if actual="$(cat "${OUTPUT}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: could not read trimmed output (%s): %s\n' \
            "${rc}" "${actual}" >&2
        return 1
    fi

    expected=$'>1\nAGA\n>2\nAGA\n>3\nAGT\n>4\nAAT\n>5\nAaT'

    if [[ "${actual}" != "${expected}" ]]; then
        printf 'FAIL: trimmed alignment mismatch\n' >&2
        printf -- '--- expected ---\n%s\n' "${expected}" >&2
        printf -- '--- actual ---\n%s\n' "${actual}" >&2
        printf -- '--- clipkit output ---\n%s\n' "${output}" >&2
        return 1
    fi

    printf 'PASS: gappy trimming with -g 0.2 produced the expected alignment\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_core_function; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
