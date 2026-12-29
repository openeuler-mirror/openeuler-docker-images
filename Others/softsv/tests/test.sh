#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="SoftSV"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local output rc version

    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${BINARY}" >&2
        return 1
    fi

    if output="$("${BINARY}" --help 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: %s --help exited %s: %s\n' \
            "${BINARY}" "${rc}" "${output}" >&2
        return 1
    fi

    version="$(printf '%s\n' "${output}" | awk '/^[[:space:]]*Version[[:space:]]/ {print $2; exit}')"
    if [[ -z "${version}" ]]; then
        printf 'FAIL: could not find upstream version line in --help output\n' >&2
        return 1
    fi

    if [[ "${version}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${version}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${version}"
}

test_example_sv_run() {
    local output rc outdir file header expected_header found_row=0
    local -a expected_headers=(
        "deletions.txt"
        "deletions_small.txt"
        "inversions.txt"
        "inversions_small.txt"
        "tandems.txt"
        "tandems_small.txt"
        "translocations.txt"
        "translocations_inverted.txt"
        "insertion_small.txt"
    )

    if [[ ! -f /opt/softsv/example/example.bam ]]; then
        printf 'FAIL: bundled example BAM missing: /opt/softsv/example/example.bam\n' >&2
        return 1
    fi
    if [[ ! -f /opt/softsv/example/example.bam.bai && \
          ! -f /opt/softsv/example/example.bai ]]; then
        printf 'FAIL: bundled example BAI missing: expected example.bam.bai or example.bai\n' >&2
        return 1
    fi

    WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/softsv-test.XXXXXX")"
    outdir="${WORK_DIR}/out"
    mkdir -p "${outdir}"

    if output="$("${BINARY}" -i /opt/softsv/example/example.bam \
            -o "${outdir}" -s 450 -d 50 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: SoftSV example run exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != *"(1) Approximate breakpoint detection:"* || \
          "${output}" != *"(2) Exact breakpoint detection:"* || \
          "${output}" != *"DONE"* ]]; then
        printf 'FAIL: SoftSV example run missing expected pipeline stages: %s\n' \
            "${output}" >&2
        return 1
    fi

    expected_header=$'Chromosome\tStart\tEnd\tSize\tSupport(Paired-End)\tSupport(Split-read)\tBreakpoint-sequence'
    for file in "${expected_headers[@]}"; do
        if [[ ! -f "${outdir}/${file}" ]]; then
            printf 'FAIL: expected output file missing: %s\n' "${file}" >&2
            return 1
        fi
        if [[ "$(wc -l < "${outdir}/${file}")" -gt 1 ]]; then
            found_row=1
        fi
    done

    header="$(sed -n '1p' "${outdir}/deletions.txt")"
    if [[ "${header}" != "${expected_header}" ]]; then
        printf 'FAIL: deletions.txt header mismatch: expected=<%s> actual=<%s>\n' \
            "${expected_header}" "${header}" >&2
        return 1
    fi

    header="$(sed -n '1p' "${outdir}/translocations.txt")"
    if [[ "${header}" != $'Chromosome1\tPosition1\tChromosome2\tPosition2\tSupport(Paired-End)\tSupport(Split-read)\tBreakpoint-sequence1\tBreakpoint-sequence2' ]]; then
        printf 'FAIL: translocations.txt header mismatch: actual=<%s>\n' \
            "${header}" >&2
        return 1
    fi

    if [[ "${found_row}" -ne 1 ]]; then
        printf 'FAIL: SoftSV produced header-only outputs with no detected variants\n' >&2
        return 1
    fi

    printf 'PASS: SoftSV example BAM produced variant output files\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_example_sv_run; then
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
