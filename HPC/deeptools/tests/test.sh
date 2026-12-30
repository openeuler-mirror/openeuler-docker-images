#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

DEEPTools="deeptools"
BAMCOVERAGE="bamCoverage"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local output rc=0

    if ! command -v "${DEEPTools}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found in PATH: %s\n' "${DEEPTools}" >&2
        return 1
    fi

    if output="$("${DEEPTools}" --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: %s --version exited %s: %s\n' \
            "${DEEPTools}" "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "deeptools ${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<deeptools %s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${output}"
}

test_bam_coverage() {
    local output rc=0 actual expected
    expected=$'chr1\t0\t10\t2\nchr1\t10\t20\t1\nchr1\t20\t40\t0'

    if ! command -v "${BAMCOVERAGE}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found in PATH: %s\n' "${BAMCOVERAGE}" >&2
        return 1
    fi

    if ! command -v python3 >/dev/null 2>&1; then
        printf 'FAIL: python3 not found in PATH\n' >&2
        return 1
    fi

    WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/deeptools-test.XXXXXX")" || {
        printf 'FAIL: could not create temporary directory\n' >&2
        return 1
    }

    if ! python3 - "${WORK_DIR}" <<'PY'
import os
import sys
import pysam

work_dir = sys.argv[1]
bam_path = os.path.join(work_dir, "input.bam")
header = {
    "HD": {"VN": "1.6", "SO": "coordinate"},
    "SQ": [{"SN": "chr1", "LN": 40}],
}
reads = [
    ("read1", 0, 5),
    ("read2", 2, 5),
    ("read3", 10, 10),
]
with pysam.AlignmentFile(bam_path, "wb", header=header) as out:
    for name, start, length in reads:
        read = pysam.AlignedSegment(out.header)
        read.query_name = name
        read.flag = 0
        read.reference_id = 0
        read.reference_start = start
        read.mapping_quality = 30
        read.cigarstring = f"{length}M"
        read.query_sequence = "A" * length
        read.query_qualities = [30] * length
        out.write(read)
pysam.index(bam_path)
PY
    then
        printf 'FAIL: could not create synthetic BAM input\n' >&2
        return 1
    fi

    if output="$("${BAMCOVERAGE}" \
        -b "${WORK_DIR}/input.bam" \
        -o "${WORK_DIR}/coverage.bedgraph" \
        --outFileFormat bedgraph \
        --binSize 10 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: %s exited %s: %s\n' \
            "${BAMCOVERAGE}" "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -s "${WORK_DIR}/coverage.bedgraph" ]]; then
        printf 'FAIL: %s did not write a non-empty bedgraph\n' \
            "${BAMCOVERAGE}" >&2
        return 1
    fi

    actual="$(cat "${WORK_DIR}/coverage.bedgraph")"
    if [[ "${actual}" != "${expected}" ]]; then
        printf 'FAIL: coverage mismatch\n  expected:\n%s\n  actual:\n%s\n' \
            "${expected}" "${actual}" >&2
        return 1
    fi

    printf 'PASS: bamCoverage bedgraph coverage values: %s\n' \
        "${actual//$'\n'/;}"
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_bam_coverage; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
