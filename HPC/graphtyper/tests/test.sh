#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

APP_NAME="graphtyper"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_binary() {
    if command -v "${APP_NAME}" >/dev/null 2>&1; then
        printf 'PASS: %s binary available on PATH\n' "${APP_NAME}"
        return 0
    fi
    printf 'FAIL: %s binary not found on PATH\n' "${APP_NAME}" >&2
    return 1
}

test_version() {
    local out rc version_line actual

    if out="$("${APP_NAME}" --help 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: %s help/version invocation exited %s:\n%s\n' \
            "${APP_NAME}" "${rc}" "${out}" >&2
        return 1
    fi

    version_line=""
    while IFS= read -r line; do
        if [[ "${line}" == "VERSION" ]]; then
            if IFS= read -r version_line; then
                break
            fi
        fi
    done <<< "${out}"

    if [[ -z "${version_line}" ]]; then
        printf 'FAIL: VERSION section not found in %s output:\n%s\n' \
            "${APP_NAME}" "${out}" >&2
        return 1
    fi

    actual="${version_line#"${version_line%%[![:space:]]*}"}"
    actual="${actual%"${actual##*[![:space:]]}"}"

    if [[ "${actual}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${actual}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${actual}"
    return 0
}

test_construct_graph() {
    local seq out rc

    WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/graphtyper-test.XXXXXX")"
    seq="$(printf 'ACGT%.0s' {1..15})"
    printf '>chr1\n%s\n' "${seq}" > "${WORK_DIR}/ref.fa"
    printf 'chr1\t60\t6\t60\t61\n' > "${WORK_DIR}/ref.fa.fai"

    if out="$(cd "${WORK_DIR}" && "${APP_NAME}" construct graph.bin ref.fa chr1:1-60 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: %s construct exited %s:\n%s\n' "${APP_NAME}" "${rc}" "${out}" >&2
        return 1
    fi

    if [[ ! -s "${WORK_DIR}/graph.bin" ]]; then
        printf 'FAIL: %s construct did not produce a non-empty graph.bin\n' "${APP_NAME}" >&2
        return 1
    fi

    if out="$(cd "${WORK_DIR}" && "${APP_NAME}" check graph.bin)"; then
        :
    else
        rc=$?
        printf 'FAIL: %s check exited %s:\n%s\n' "${APP_NAME}" "${rc}" "${out}" >&2
        return 1
    fi

    if [[ "${out}" != "1 ${seq}" ]]; then
        printf 'FAIL: graph round-trip mismatch: expected=<1 %s> actual=<%s>\n' \
            "${seq}" "${out}" >&2
        return 1
    fi

    printf 'PASS: graphtyper constructed and verified graph for chr1:1-60\n'
    return 0
}

main() {
    local failures=0

    test_binary || failures=$((failures + 1))
    test_version || failures=$((failures + 1))
    test_construct_graph || failures=$((failures + 1))

    if [[ "${failures}" -eq 0 ]]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
    return 1
}

main "$@"
