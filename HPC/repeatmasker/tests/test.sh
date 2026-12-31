#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="RepeatMasker"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

find_binary() {
    if command -v "${BINARY}" >/dev/null 2>&1; then
        command -v "${BINARY}"
        return 0
    fi
    if [[ -x "/usr/local/RepeatMasker/${BINARY}" ]]; then
        printf '%s\n' "/usr/local/RepeatMasker/${BINARY}"
        return 0
    fi
    return 1
}

test_version() {
    local binary output rc actual actual_version

    if ! binary="$(find_binary)"; then
        printf 'FAIL: binary not found: %s\n' "${BINARY}" >&2
        return 1
    fi

    if output="$("${binary}" -v 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: version command exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    actual="${output%%$'\n'*}"
    actual_version="${actual#RepeatMasker version }"
    if [[ "${actual_version}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s> full_output=<%s>\n' \
            "${EXPECTED_VERSION}" "${actual_version}" "${output}" >&2
        return 1
    fi
    if [[ "${actual}" != "RepeatMasker version ${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: unexpected version banner: actual=<%s> expected=<%s>\n' \
            "${actual}" "RepeatMasker version ${EXPECTED_VERSION}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${actual}"
}

test_custom_library_search() {
    local binary output rc query library outfile masked
    local repeat_seq flank_left flank_right

    if ! binary="$(find_binary)"; then
        printf 'FAIL: binary not found: %s\n' "${BINARY}" >&2
        return 1
    fi

    WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/repeatmasker-test.XXXXXX")" || {
        printf 'FAIL: could not create temporary directory\n' >&2
        return 1
    }

    repeat_seq="AGCGGGCGGCGGTCGTGGGCGGGGTTGCAGGCGAGGCTCAACGAACGCTGGTCTGACCGTCGGCGCTCCCTGTTGCCGGGCCCTGAGCAAGTGGCTTCATGAACCCCGTGACGTTGGCCATGGAGATAAGACCACTGGGTGATGGTTTAAGGAAGATAACGTGTAAAGGGCTAAGGACTGTCGGTGGAAATCAGGGGTGCAGGAGAAATGGATAAACAGCCAGAGGTCAACTCGGACTTTGTACATAGGACATGGTGCCAGGCCCTGCCAGGAAGTGCAGATCGAAGCTAGGCTCACGAG"
    flank_left="GAGGCTGGAGGTGGGGGGTGGGGAGGCAACGGATGGACATGGACTTCCTGGGCTGGGCTCTGTGACAGCAGAGTAGACTCTGTCCTGGGACTTGGTGGTGCTACCCTTGGCCTCCCACAG"
    flank_right="TCCTGCCACCCTGCTGCCGCCACCATGCTGCCCCCTGGGACTGCGACCCTCTTGACTCTGCTCCTGGCAGCTGGCTCGCTGGGCCAGAAGCCTCAGAGGCCACGCCGGCCCGC"

    library="${WORK_DIR}/library.fa"
    query="${WORK_DIR}/query.fa"

    printf '>TestRepeat#SINE/Alu\n%s\n' "${repeat_seq}" > "${library}"
    printf '>query1\n%s%s%s\n' "${flank_left}" "${repeat_seq}" "${flank_right}" > "${query}"

    if output="$("${binary}" -engine rmblast -lib "${library}" -nolow -no_is -dir "${WORK_DIR}" "${query}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: RepeatMasker search exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    outfile="${WORK_DIR}/query.fa.out"
    masked="${WORK_DIR}/query.fa.masked"

    if [[ ! -s "${outfile}" ]]; then
        printf 'FAIL: annotation output missing or empty: %s\n' "${outfile}" >&2
        return 1
    fi

    if ! grep -q 'TestRepeat' "${outfile}"; then
        printf 'FAIL: custom repeat TestRepeat was not annotated in output\n' >&2
        return 1
    fi

    if [[ ! -s "${masked}" ]]; then
        printf 'FAIL: masked sequence output missing or empty: %s\n' "${masked}" >&2
        return 1
    fi

    if ! grep -q 'NNNNNNNNNN' "${masked}"; then
        printf 'FAIL: matched repeat was not masked in output sequence\n' >&2
        return 1
    fi

    printf 'PASS: custom library search annotated and masked TestRepeat\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_custom_library_search; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
