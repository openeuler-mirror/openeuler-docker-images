#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="macs3"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local output rc=0

    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${BINARY}" >&2
        return 1
    fi

    output="$("${BINARY}" --version 2>&1)" || rc=$?
    if (( rc != 0 )); then
        printf 'FAIL: %s --version exited %s: %s\n' \
            "${BINARY}" "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${BINARY} ${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s %s> actual=<%s>\n' \
            "${BINARY}" "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${output}"
}

test_filterdup() {
    local input="${WORK_DIR}/filterdup_in.bed"
    local output_bed="${WORK_DIR}/filterdup_out.bed"
    local output rc=0 count=0 i
    local -a lines expected

    printf 'chr1\t1000\t1050\t.\t0\t+\n' > "${input}"
    printf 'chr1\t1000\t1050\t.\t0\t+\n' >> "${input}"
    printf 'chr1\t1000\t1050\t.\t0\t+\n' >> "${input}"
    printf 'chr1\t2000\t2050\t.\t0\t+\n' >> "${input}"
    printf 'chr1\t3000\t3050\t.\t0\t+\n' >> "${input}"

    output="$("${BINARY}" filterdup \
        -i "${input}" -f BED --keep-dup 1 --threads 1 --verbose 0 \
        -o "${output_bed}" 2>&1)" || rc=$?
    if (( rc != 0 )); then
        printf 'FAIL: filterdup exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -s "${output_bed}" ]]; then
        printf 'FAIL: filterdup did not write BED output: %s\n' \
            "${output_bed}" >&2
        return 1
    fi

    mapfile -t lines < "${output_bed}"
    expected=(
        $'chr1\t1000\t1050\t.\t.\t+'
        $'chr1\t2000\t2050\t.\t.\t+'
        $'chr1\t3000\t3050\t.\t.\t+'
    )

    if (( ${#lines[@]} != ${#expected[@]} )); then
        printf 'FAIL: filterdup kept %s records, expected %s\n' \
            "${#lines[@]}" "${#expected[@]}" >&2
        return 1
    fi

    for (( i = 0; i < ${#expected[@]}; i++ )); do
        if [[ "${lines[i]}" != "${expected[i]}" ]]; then
            printf 'FAIL: filterdup record %s mismatch: expected=<%s> actual=<%s>\n' \
                "${i}" "${expected[i]}" "${lines[i]}" >&2
            return 1
        fi
        count=$(( count + 1 ))
    done

    printf 'PASS: filterdup removed duplicate tags and wrote %s BED records\n' \
        "${count}"
}

generate_treatment_bed() {
    local bed="$1" i pos

    : > "${bed}"
    for (( i = 0; i < 1000; i++ )); do
        pos=$(( 100000 + i ))
        printf 'chr1\t%d\t%d\t.\t0\t+\n' \
            "${pos}" "$(( pos + 50 ))" >> "${bed}"
    done
    for (( i = 0; i < 400; i++ )); do
        pos=$(( 200000 + i * 2000 ))
        printf 'chr1\t%d\t%d\t.\t0\t+\n' \
            "${pos}" "$(( pos + 50 ))" >> "${bed}"
    done
}

test_callpeak() {
    local treat="${WORK_DIR}/treatment.bed"
    local outdir="${WORK_DIR}/callpeak_out"
    local narrow="${outdir}/macs3test_peaks.narrowPeak"
    local output rc=0
    local chrom start end rest peak_count=0 overlap=0

    generate_treatment_bed "${treat}"
    mkdir -p "${outdir}"

    output="$("${BINARY}" callpeak \
        -t "${treat}" -f BED --nomodel --extsize 100 --keep-dup all \
        -g 1000000 -n macs3test --outdir "${outdir}" -q 0.05 \
        --threads 1 --verbose 0 2>&1)" || rc=$?
    if (( rc != 0 )); then
        printf 'FAIL: callpeak exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -s "${narrow}" ]]; then
        printf 'FAIL: callpeak did not write narrowPeak output: %s\n' \
            "${narrow}" >&2
        printf 'INFO: callpeak output:\n%s\n' "${output}" >&2
        return 1
    fi

    while IFS=$'\t' read -r chrom start end rest; do
        [[ -n "${chrom}" ]] || continue
        peak_count=$(( peak_count + 1 ))
        if [[ "${chrom}" == "chr1" ]] \
            && [[ "${start}" =~ ^[0-9]+$ ]] \
            && [[ "${end}" =~ ^[0-9]+$ ]]; then
            if (( start < 102000 && end > 100000 )); then
                overlap=1
            fi
        fi
    done < "${narrow}"

    if (( peak_count == 0 )); then
        printf 'FAIL: callpeak narrowPeak output contains no peaks: %s\n' \
            "${narrow}" >&2
        return 1
    fi

    if (( overlap != 1 )); then
        printf 'FAIL: called peaks do not overlap enriched chr1:100000-101099 region\n' >&2
        printf 'INFO: narrowPeak contents:\n' >&2
        while IFS= read -r line; do
            printf '%s\n' "${line}" >&2
        done < "${narrow}"
        return 1
    fi

    printf 'PASS: callpeak called %s peak(s) overlapping enriched chr1 region\n' \
        "${peak_count}"
}

main() {
    local failures=0

    WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/macs3-test.XXXXXX")"

    if ! test_version; then
        failures=$(( failures + 1 ))
    fi
    if ! test_filterdup; then
        failures=$(( failures + 1 ))
    fi
    if ! test_callpeak; then
        failures=$(( failures + 1 ))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
    return 0
}

main "$@"
