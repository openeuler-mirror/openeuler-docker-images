#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="bedtools"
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
        printf 'FAIL: bedtools --version exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "bedtools v${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "bedtools v${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact bedtools version: %s\n' "${output}"
}

test_intersect() {
    local output rc expected

    if ! WORK_DIR="$(mktemp -d)"; then
        printf 'FAIL: unable to create temporary directory\n' >&2
        return 1
    fi

    cat > "${WORK_DIR}/a.bed" <<'BED'
chr1	100	200	A
chr1	300	400	B
chr2	50	100	C
BED
    cat > "${WORK_DIR}/b.bed" <<'BED'
chr1	150	250	X
chr2	60	70	Y
BED

    if output="$("${BINARY}" intersect -wa -a "${WORK_DIR}/a.bed" -b "${WORK_DIR}/b.bed" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: bedtools intersect exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    expected="$(printf 'chr1\t100\t200\tA\nchr2\t50\t100\tC')"
    if [[ "${output}" != "${expected}" ]]; then
        printf 'FAIL: intersect result mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${output}" >&2
        return 1
    fi

    printf 'PASS: bedtools intersect reports the expected overlapping intervals\n'
}

test_merge() {
    local output rc expected

    if [[ -z "${WORK_DIR}" || ! -d "${WORK_DIR}" ]]; then
        if ! WORK_DIR="$(mktemp -d)"; then
            printf 'FAIL: unable to create temporary directory\n' >&2
            return 1
        fi
    fi

    cat > "${WORK_DIR}/sorted.bed" <<'BED'
chr1	100	200
chr1	150	250
chr1	300	400
chr2	10	20
BED

    if output="$("${BINARY}" merge -i "${WORK_DIR}/sorted.bed" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: bedtools merge exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    expected="$(printf 'chr1\t100\t250\nchr1\t300\t400\nchr2\t10\t20')"
    if [[ "${output}" != "${expected}" ]]; then
        printf 'FAIL: merge result mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${output}" >&2
        return 1
    fi

    printf 'PASS: bedtools merge combines overlapping intervals as expected\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_intersect; then
        failures=$((failures + 1))
    fi
    if ! test_merge; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
