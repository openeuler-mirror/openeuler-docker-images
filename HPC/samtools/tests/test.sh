#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"
BINARY="samtools"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local output rc first_line

    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${BINARY}" >&2
        return 1
    fi

    if output="$("${BINARY}" --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: --version exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    first_line="${output%%$'\n'*}"
    if [[ "${first_line}" != "samtools ${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<samtools %s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${first_line}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${first_line}"
}

test_sam_bam_roundtrip() {
    local input="${WORK_DIR}/roundtrip.sam"
    local bam="${WORK_DIR}/roundtrip.bam"
    local output rc
    local expected

    cat > "${input}" <<'EOF'
@HD	VN:1.6	SO:unsorted
@SQ	SN:chr1	LN:1000
read1	0	chr1	10	60	4M	*	0	0	ACGT	IIII
read2	16	chr1	20	60	4M	*	0	0	TGCA	IIII
EOF

    if output="$("${BINARY}" view -b "${input}" 2>&1 1>"${bam}")"; then
        :
    else
        rc=$?
        printf 'FAIL: SAM to BAM conversion exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -s "${bam}" ]]; then
        printf 'FAIL: BAM output missing or empty: %s\n' "${bam}" >&2
        return 1
    fi

    if output="$("${BINARY}" view "${bam}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: BAM to SAM readback exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    expected=$'read1\t0\tchr1\t10\t60\t4M\t*\t0\t0\tACGT\tIIII\nread2\t16\tchr1\t20\t60\t4M\t*\t0\t0\tTGCA\tIIII'
    if [[ "${output}" != "${expected}" ]]; then
        printf 'FAIL: roundtrip records mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${output}" >&2
        return 1
    fi

    printf 'PASS: SAM to BAM conversion and BAM to SAM readback preserved records\n'
}

test_flagstat() {
    local input="${WORK_DIR}/flagstat.sam"
    local bam="${WORK_DIR}/flagstat.bam"
    local output rc total_line mapped_line line
    local lines=()

    cat > "${input}" <<'EOF'
@HD	VN:1.6	SO:unsorted
@SQ	SN:chr1	LN:1000
read1	0	chr1	10	60	4M	*	0	0	ACGT	IIII
read2	16	chr1	20	60	4M	*	0	0	TGCA	IIII
EOF

    if output="$("${BINARY}" view -b "${input}" 2>&1 1>"${bam}")"; then
        :
    else
        rc=$?
        printf 'FAIL: flagstat setup conversion exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if output="$("${BINARY}" flagstat "${bam}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: flagstat exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    mapfile -t lines <<< "${output}"
    if (( ${#lines[@]} < 7 )); then
        printf 'FAIL: flagstat produced too few output lines: %s\n' "${output}" >&2
        return 1
    fi
    total_line="${lines[0]}"
    mapped_line=""
    for line in "${lines[@]}"; do
        if [[ "${line}" == *" mapped ("* ]]; then
            mapped_line="${line}"
            break
        fi
    done
    if [[ "${total_line}" != "2 + 0 in total (QC-passed reads + QC-failed reads)" ]]; then
        printf 'FAIL: flagstat total mismatch: actual=<%s>\n' "${total_line}" >&2
        return 1
    fi
    if [[ "${mapped_line}" != "2 + 0 mapped (100.00% : N/A)" ]]; then
        printf 'FAIL: flagstat mapped mismatch: actual=<%s>\n' "${mapped_line}" >&2
        return 1
    fi

    printf 'PASS: flagstat reported 2 mapped reads\n'
}

main() {
    local failures=0

    if ! WORK_DIR="$(mktemp -d)"; then
        printf 'FAIL: unable to create temporary directory\n' >&2
        return 1
    fi

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_sam_bam_roundtrip; then
        failures=$((failures + 1))
    fi
    if ! test_flagstat; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
