#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"
BINARY="fastp"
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
        printf 'FAIL: version command exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${BINARY} ${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${BINARY} ${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${output}"
}

test_preprocessing() {
    local input output html json rc stderr_file line_count

    WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/fastp-test.XXXXXX")" || {
        printf 'FAIL: could not create temporary directory\n' >&2
        return 1
    }
    input="${WORK_DIR}/in.fq"
    output="${WORK_DIR}/out.fq"
    html="${WORK_DIR}/fastp.html"
    json="${WORK_DIR}/fastp.json"
    stderr_file="${WORK_DIR}/stderr.log"

    cat > "${input}" <<'FASTQ'
@read1
ACGTACGTACGTACGTACGTACGTACGTACGTACGTACGT
+
IIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIII
@read2
TTTTGGGGCCCCAAAATTTTGGGGCCCCAAAATTTTGGGG
+
IIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIII
FASTQ

    if "${BINARY}" -i "${input}" -o "${output}" -h "${html}" -j "${json}" \
        >/dev/null 2>"${stderr_file}"; then
        :
    else
        rc=$?
        printf 'FAIL: fastp preprocessing exited %s\n' "${rc}" >&2
        cat "${stderr_file}" >&2
        return 1
    fi

    if [[ ! -s "${output}" ]]; then
        printf 'FAIL: fastp produced no output FastQ\n' >&2
        return 1
    fi

    line_count="$(wc -l < "${output}")"
    if [[ "${line_count}" -ne 8 ]]; then
        printf 'FAIL: expected 8 lines (2 FASTQ records) in output, got %s\n' \
            "${line_count}" >&2
        return 1
    fi

    if ! grep -Fqx '@read1' "${output}" || ! grep -Fqx '@read2' "${output}"; then
        printf 'FAIL: output FastQ does not contain the expected read identifiers\n' >&2
        return 1
    fi

    if [[ ! -s "${html}" ]]; then
        printf 'FAIL: fastp did not produce a non-empty HTML report\n' >&2
        return 1
    fi

    if [[ ! -s "${json}" ]]; then
        printf 'FAIL: fastp did not produce a non-empty JSON report\n' >&2
        return 1
    fi

    if ! grep -Fq "\"fastp_version\": \"${EXPECTED_VERSION}\"" "${json}"; then
        printf 'FAIL: JSON report missing fastp_version %s\n' "${EXPECTED_VERSION}" >&2
        return 1
    fi

    if [[ "$(grep -Fc '"total_reads":2,' "${json}")" -lt 2 ]]; then
        printf 'FAIL: JSON report before/after filtering totals do not both equal 2\n' >&2
        return 1
    fi

    printf 'PASS: fastp processed 2 reads and generated HTML/JSON reports\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_preprocessing; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
