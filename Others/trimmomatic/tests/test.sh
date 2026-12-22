#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

JAR="/opt/trimmomatic/trimmomatic.jar"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local output version suffix

    if [[ ! -r "${JAR}" ]]; then
        printf 'FAIL: trimmomatic jar not found: %s\n' "${JAR}" >&2
        return 1
    fi

    if output="$(java -jar "${JAR}" -version 2>&1)"; then
        :
    else
        printf 'FAIL: version command failed: %s\n' "${output}" >&2
        return 1
    fi

    if [[ "${output}" == "${EXPECTED_VERSION}" ]]; then
        printf 'PASS: exact version: %s\n' "${output}"
        return 0
    fi

    if [[ "${output}" == "${EXPECTED_VERSION}"+* ]]; then
        version="${EXPECTED_VERSION}"
        suffix="${output#"${version}"+}"
        if [[ "${suffix}" =~ ^[0-9a-f]{7}(-dirty)?$ ]]; then
            printf 'PASS: exact version with build metadata: %s\n' "${output}"
            return 0
        fi
    fi

    printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
        "${EXPECTED_VERSION}" "${output}" >&2
    return 1
}

test_se_trimming() {
    local input output expected actual

    WORK_DIR="$(mktemp -d)" || {
        printf 'FAIL: unable to create temporary directory\n' >&2
        return 1
    }
    input="${WORK_DIR}/input.fq"
    output="${WORK_DIR}/output.fq"

    printf '@read1\nACGTACGTACGTACGTACGT\n+\nIIIIIIIIIIIIIIIIIIII\n@read2\nACGTACGTACGT\n+\nIIIIIIIIIIII\n' > "${input}"

    if actual="$(java -jar "${JAR}" SE -phred33 -threads 1 "${input}" "${output}" HEADCROP:4 MINLEN:10 2>&1)"; then
        :
    else
        printf 'FAIL: SE trimming command failed: %s\n' "${actual}" >&2
        return 1
    fi

    if [[ ! -s "${output}" ]]; then
        printf 'FAIL: SE trimming produced no output file: %s\n' "${output}" >&2
        return 1
    fi

    expected=$'@read1\nACGTACGTACGTACGT\n+\nIIIIIIIIIIIIIIII'
    actual="$(<"${output}")"

    if [[ "${actual}" != "${expected}" ]]; then
        printf 'FAIL: SE trimming output mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${actual}" >&2
        return 1
    fi

    printf 'PASS: SE trimming removed 4 leading bases and dropped short read\n'
    return 0
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_se_trimming; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
    return 0
}

main "$@"
