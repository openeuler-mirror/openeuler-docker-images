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

prepare_inputs() {
    printf '>target1\nTTGGCATCTATCCTATCACAAATTGAATGCTAGGAAGACAAAATTTGGTCTATGACCACAGGGACCTTATACATGTTGTCATTCTGATTAACAATTAAATAATTGACGGCTCTTTACATTCTTAATGGGTGTACTTATTCTTTATACTGCTCTCAGGTTTGATATGACTCATTAATCACTTGGGTGTCATGGAACAGAGT\n' > "${WORK_DIR}/target.fa"
    printf '>query1\nGCTAGGAAGACAAAATTTGGTCTATGACCACAGGGACCTTATACATGTTGTCATTCTGATTAACAATTAAAT\n' > "${WORK_DIR}/query.fa"
}

run_alignment() {
    local binary="$1"
    local target="$2"
    local query="$3"
    local out="$4"

    "${binary}" "${target}" "${query}" \
        --format=general:name1,name2,identity --output="${out}"
}

first_data_line() {
    local out="$1"
    local line

    while IFS= read -r line; do
        if [[ -n "${line}" && "${line}" != \#* ]]; then
            printf '%s\n' "${line}"
            return 0
        fi
    done < "${out}"
    return 0
}

test_version() {
    local output first_line reported pattern

    if ! output="$(lastz --version:noerror 2>&1)"; then
        printf 'FAIL: lastz --version:noerror failed: %s\n' "${output}" >&2
        return 1
    fi

    first_line="${output%%$'\n'*}"
    pattern='^[^[:space:]]+ \(version ([^[:space:]]+) released ([^)]+)\)$'
    if [[ ! "${first_line}" =~ ${pattern} ]]; then
        printf 'FAIL: lastz unexpected version output: <%s>\n' "${first_line}" >&2
        return 1
    fi

    reported="${BASH_REMATCH[1]}"
    if [[ "${reported}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: lastz version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${reported}" >&2
        return 1
    fi

    printf 'PASS: lastz reports exact version %s\n' "${reported}"
}

test_version_d() {
    local output first_line reported pattern

    if ! output="$(lastz_D --version:noerror 2>&1)"; then
        printf 'FAIL: lastz_D --version:noerror failed: %s\n' "${output}" >&2
        return 1
    fi

    first_line="${output%%$'\n'*}"
    pattern='^[^[:space:]]+ \(version ([^[:space:]]+) released ([^)]+)\)$'
    if [[ ! "${first_line}" =~ ${pattern} ]]; then
        printf 'FAIL: lastz_D unexpected version output: <%s>\n' "${first_line}" >&2
        return 1
    fi

    reported="${BASH_REMATCH[1]}"
    if [[ "${reported}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: lastz_D version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${reported}" >&2
        return 1
    fi

    printf 'PASS: lastz_D reports exact version %s\n' "${reported}"
}

test_alignment() {
    local out="${WORK_DIR}/lastz.tsv"
    local found=""
    local expected=$'target1\tquery1\t72/72\t100.0%'

    prepare_inputs
    if ! run_alignment lastz "${WORK_DIR}/target.fa" "${WORK_DIR}/query.fa" "${out}"; then
        printf 'FAIL: lastz alignment command exited non-zero\n' >&2
        return 1
    fi
    if [[ ! -r "${out}" ]]; then
        printf 'FAIL: lastz did not create readable output %s\n' "${out}" >&2
        return 1
    fi

    found="$(first_data_line "${out}")"
    if [[ -z "${found}" ]]; then
        printf 'FAIL: lastz produced no alignment data line\n' >&2
        return 1
    fi
    if [[ "${found}" != "${expected}" ]]; then
        printf 'FAIL: lastz alignment mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${found}" >&2
        return 1
    fi

    printf 'PASS: lastz alignment: %s\n' "${found}"
}

test_alignment_d() {
    local out="${WORK_DIR}/lastz_D.tsv"
    local found=""
    local expected=$'target1\tquery1\t72/72\t100.0%'

    prepare_inputs
    if ! run_alignment lastz_D "${WORK_DIR}/target.fa" "${WORK_DIR}/query.fa" "${out}"; then
        printf 'FAIL: lastz_D alignment command exited non-zero\n' >&2
        return 1
    fi
    if [[ ! -r "${out}" ]]; then
        printf 'FAIL: lastz_D did not create readable output %s\n' "${out}" >&2
        return 1
    fi

    found="$(first_data_line "${out}")"
    if [[ -z "${found}" ]]; then
        printf 'FAIL: lastz_D produced no alignment data line\n' >&2
        return 1
    fi
    if [[ "${found}" != "${expected}" ]]; then
        printf 'FAIL: lastz_D alignment mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${found}" >&2
        return 1
    fi

    printf 'PASS: lastz_D alignment: %s\n' "${found}"
}

test_alignment_revcomp() {
    local rc_query="${WORK_DIR}/query_rc.fa"
    local out="${WORK_DIR}/lastz_rc.tsv"
    local found=""
    local expected=$'target1\tquery_rc\t72/72\t100.0%'

    prepare_inputs
    printf '>query_rc\nATTTAATTGTTAATCAGAATGACAACATGTATAAGGTCCCTGTGGTCATAGACCAAATTTTGTCTTCCTAGC\n' > "${rc_query}"
    if ! run_alignment lastz "${WORK_DIR}/target.fa" "${rc_query}" "${out}"; then
        printf 'FAIL: lastz reverse-complement alignment command exited non-zero\n' >&2
        return 1
    fi
    if [[ ! -r "${out}" ]]; then
        printf 'FAIL: lastz did not create readable output %s\n' "${out}" >&2
        return 1
    fi

    found="$(first_data_line "${out}")"
    if [[ -z "${found}" ]]; then
        printf 'FAIL: lastz produced no reverse-complement alignment data line\n' >&2
        return 1
    fi
    if [[ "${found}" != "${expected}" ]]; then
        printf 'FAIL: lastz reverse-complement alignment mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${found}" >&2
        return 1
    fi

    printf 'PASS: lastz reverse-complement alignment: %s\n' "${found}"
}

test_alignment_nohit() {
    local nohit_query="${WORK_DIR}/query_nohit.fa"
    local out="${WORK_DIR}/lastz_nohit.tsv"
    local found=""

    prepare_inputs
    printf '>query_nohit\nAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA\n' > "${nohit_query}"
    if ! lastz "${WORK_DIR}/target.fa" "${nohit_query}" \
        --format=general:name1,name2,identity --output="${out}"; then
        printf 'FAIL: lastz no-hit command exited non-zero\n' >&2
        return 1
    fi
    if [[ ! -r "${out}" ]]; then
        printf 'FAIL: lastz did not create readable output %s\n' "${out}" >&2
        return 1
    fi

    found="$(first_data_line "${out}")"
    if [[ -n "${found}" ]]; then
        printf 'FAIL: unexpected alignment for non-matching query: <%s>\n' "${found}" >&2
        return 1
    fi

    printf 'PASS: non-matching query produced no alignment\n'
}

main() {
    local failures=0

    if ! WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/lastz-test.XXXXXX")"; then
        printf 'FAIL: unable to create temporary directory\n' >&2
        return 1
    fi

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_version_d; then
        failures=$((failures + 1))
    fi
    if ! test_alignment; then
        failures=$((failures + 1))
    fi
    if ! test_alignment_d; then
        failures=$((failures + 1))
    fi
    if ! test_alignment_revcomp; then
        failures=$((failures + 1))
    fi
    if ! test_alignment_nohit; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
