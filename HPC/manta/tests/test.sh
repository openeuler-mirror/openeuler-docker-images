#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

DEMO_SCRIPT="/opt/manta/bin/runMantaWorkflowDemo.py"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local output rc

    if ! command -v configManta.py >/dev/null 2>&1; then
        printf 'FAIL: configManta.py not found on PATH\n' >&2
        return 1
    fi

    if output="$(configManta.py --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: configManta.py --version exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${output}"
}

test_demo_workflow() {
    local output rc results_vcf

    if [[ ! -f "${DEMO_SCRIPT}" ]]; then
        printf 'FAIL: demo script missing at %s\n' \
            "${DEMO_SCRIPT}" >&2
        return 1
    fi

    WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/manta-test.XXXXXX")"

    if output="$(cd "${WORK_DIR}" && python "${DEMO_SCRIPT}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: Manta demo workflow exited %s\n%s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    results_vcf="${WORK_DIR}/MantaDemoAnalysis/results/variants/somaticSV.vcf.gz"
    if [[ ! -s "${results_vcf}" ]]; then
        printf 'FAIL: demo did not produce expected VCF: %s\n' \
            "${results_vcf}" >&2
        printf '%s\n' "${output}" >&2
        return 1
    fi

    printf 'PASS: Manta demo workflow produced verified somatic SV calls\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_demo_workflow; then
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
