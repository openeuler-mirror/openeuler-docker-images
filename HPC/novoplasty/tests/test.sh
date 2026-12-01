#!/bin/bash

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

NOVOPLASTY_BIN="/usr/local/bin/NOVOPlasty.pl"
FILTER_READS_BIN="/usr/local/bin/filter_reads.pl"
PERL_BIN="perl"

WORKDIR=""
cleanup() {
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

test_binary() {
    local missing=""
    if ! command -v "${PERL_BIN}" >/dev/null 2>&1; then
        missing=" ${PERL_BIN}"
    fi
    if [ ! -x "${NOVOPLASTY_BIN}" ]; then
        missing="${missing} ${NOVOPLASTY_BIN}"
    fi
    if [ ! -x "${FILTER_READS_BIN}" ]; then
        missing="${missing} ${FILTER_READS_BIN}"
    fi
    if [ -n "${missing}" ]; then
        printf 'FAIL: missing NOVOPlasty tool(s):%s\n' "${missing}" >&2
        return 1
    fi
    printf 'PASS: NOVOPlasty.pl and filter_reads.pl present and executable\n'
}

test_version() {
    local out
    out="$( "${PERL_BIN}" "${NOVOPLASTY_BIN}" 2>&1 || true )"
    if printf '%s\n' "${out}" | grep -Fqx "Version ${EXPECTED_VERSION}"; then
        printf 'PASS: exact NOVOPlasty version: %s\n' "${EXPECTED_VERSION}"
        return 0
    fi
    printf 'FAIL: expected banner line "Version %s" not found; output:\n%s\n' \
        "${EXPECTED_VERSION}" "${out}" >&2
    return 1
}

test_filter_reads() {
    local out rc ref fwd rev qual r1 r2
    WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/novoplasty-test.XXXXXX")"

    ref="$(printf 'ACGT%.0s' {1..16})"
    fwd="$(printf 'ACGT%.0s' {1..5})"
    rev="$(printf 'GTAC%.0s' {1..5})"
    qual="$(printf 'I%.0s' {1..20})"

    printf '>reference\n%s\n' "${ref}" > "${WORKDIR}/reference.fasta"
    printf '@read1/1\n%s\n+\n%s\n' "${fwd}" "${qual}" > "${WORKDIR}/R1.fastq"
    printf '@read1/2\n%s\n+\n%s\n' "${rev}" "${qual}" > "${WORKDIR}/R2.fastq"

    out="$( cd "${WORKDIR}" && "${PERL_BIN}" "${FILTER_READS_BIN}" \
        -1 R1.fastq -2 R2.fastq -ref reference.fasta -out testproj 2>&1 )"
    rc=$?

    if [ "${rc}" -ne 0 ]; then
        printf 'FAIL: filter_reads.pl exited %s:\n%s\n' "${rc}" "${out}" >&2
        return 1
    fi

    r1="${WORKDIR}/Filtered_reads_testproj_R1.fastq"
    r2="${WORKDIR}/Filtered_reads_testproj_R2.fastq"

    if [ ! -s "${r1}" ] || [ ! -s "${r2}" ]; then
        printf 'FAIL: filter_reads.pl did not produce non-empty output files\n' >&2
        return 1
    fi
    if ! grep -q "${fwd}" "${r1}"; then
        printf 'FAIL: forward read sequence missing from %s\n' "${r1}" >&2
        return 1
    fi
    if ! grep -q "${rev}" "${r2}"; then
        printf 'FAIL: reverse read sequence missing from %s\n' "${r2}" >&2
        return 1
    fi

    printf 'PASS: filter_reads.pl filtered paired-end reads against reference\n'
}

main() {
    local failures=0

    if ! test_binary; then
        failures=$((failures + 1))
    fi
    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_filter_reads; then
        failures=$((failures + 1))
    fi

    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
    return 1
}

main "$@"