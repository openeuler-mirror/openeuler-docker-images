#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="trf"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local output rc reported expected_reported

    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${BINARY}" >&2
        return 1
    fi

    if output="$("${BINARY}" -v 2>&1)"; then
        rc=0
    else
        rc=$?
    fi
    if (( rc != 0 )); then
        printf 'FAIL: trf -v exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    reported=""
    if [[ "${output}" =~ Tandem\ Repeats\ Finder,\ Version\ ([0-9][0-9.]*) ]]; then
        reported="${BASH_REMATCH[1]}"
    fi
    if [[ -z "${reported}" ]]; then
        printf 'FAIL: unable to parse version from banner: %s\n' "${output}" >&2
        return 1
    fi

    # Upstream v4.09.1 prints its compile-time versionstring, which is "4.09"
    # (src/tr30dat.h). Derive the expected reported string from EXPECTED_VERSION.
    expected_reported="${EXPECTED_VERSION%.*}"
    if [[ "${reported}" != "${expected_reported}" ]]; then
        printf 'FAIL: version mismatch: expected reported=<%s> actual=<%s> full=<%s>\n' \
            "${expected_reported}" "${reported}" "${output}" >&2
        return 1
    fi

    printf 'PASS: trf reports upstream version %s for %s\n' "${reported}" "${EXPECTED_VERSION}"
}

test_ngs_repeat_detection() {
    local output rc expected

    WORK_DIR="$(mktemp -d)"
    printf '>repeat\nTCATCGGTCATCGGTCATCGGTCATCGGTCATCGG\n' > "${WORK_DIR}/input.fasta"

    if output="$(cd "${WORK_DIR}" && "${BINARY}" input.fasta 2 7 7 80 10 50 500 -ngs 2>&1)"; then
        rc=0
    else
        rc=$?
    fi
    if (( rc != 0 )); then
        printf 'FAIL: trf -ngs exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    expected='@repeat
1 35 7 5.0 7 100 0 70 14 28 28 28 1.95 TCATCGG TCATCGGTCATCGGTCATCGGTCATCGGTCATCGG . .'
    if [[ "${output}" != "${expected}" ]]; then
        printf 'FAIL: -ngs repeat output mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${output}" >&2
        return 1
    fi

    printf 'PASS: trf detected TCH repeat (period 7, 5 copies) via -ngs output\n'
}

test_dat_file_output() {
    local output rc dat run_dir expected_row expected_reported found_row found_version line

    if [[ -z "${WORK_DIR}" || ! -d "${WORK_DIR}" ]]; then
        WORK_DIR="$(mktemp -d)"
    fi
    run_dir="${WORK_DIR}/datrun"
    mkdir -p "${run_dir}"
    printf '>repeat\nTCATCGGTCATCGGTCATCGGTCATCGGTCATCGG\n' > "${run_dir}/input.fasta"

    if output="$(cd "${run_dir}" && "${BINARY}" input.fasta 2 7 7 80 10 50 500 -d -h 2>&1)"; then
        rc=0
    else
        rc=$?
    fi

    # For a single-sequence file upstream TRFControlRoutine returns 1 on success.
    if (( rc != 1 )); then
        printf 'FAIL: trf single-sequence run exited %s (expected 1 on success): %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    dat="${run_dir}/input.fasta.2.7.7.80.10.50.500.dat"
    if [[ ! -s "${dat}" ]]; then
        printf 'FAIL: expected .dat output missing or empty: %s\n' "${dat}" >&2
        return 1
    fi

    expected_reported="${EXPECTED_VERSION%.*}"
    expected_row='1 35 7 5.0 7 100 0 70 14 28 28 28 1.95 TCATCGG TCATCGGTCATCGGTCATCGGTCATCGGTCATCGG'
    found_row=0
    found_version=0
    while IFS= read -r line; do
        if [[ "${line}" == "${expected_row}" ]]; then
            found_row=1
        fi
        if [[ "${line}" == "Version ${expected_reported}" ]]; then
            found_version=1
        fi
    done < "${dat}"

    if (( found_version == 0 )); then
        printf 'FAIL: .dat missing Version %s header\n' "${expected_reported}" >&2
        return 1
    fi
    if (( found_row == 0 )); then
        printf 'FAIL: .dat missing expected repeat row: %s\n' "${expected_row}" >&2
        return 1
    fi

    if compgen -G "${run_dir}/*.html" >/dev/null; then
        printf 'FAIL: -h should suppress html output but html files were created\n' >&2
        return 1
    fi

    printf 'PASS: trf wrote .dat with Version header and expected repeat row\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_ngs_repeat_detection; then
        failures=$((failures + 1))
    fi
    if ! test_dat_file_output; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
