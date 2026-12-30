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

test_version() {
    local output rc expected

    if ! command -v java >/dev/null 2>&1; then
        printf 'FAIL: java not found on PATH\n' >&2
        return 1
    fi
    if [[ -z "${GRIDSS_JAR:-}" || ! -f "${GRIDSS_JAR}" ]]; then
        printf 'FAIL: GRIDSS_JAR is not set or missing: %s\n' \
            "${GRIDSS_JAR:-<unset>}" >&2
        return 1
    fi

    expected="${EXPECTED_VERSION}-gridss"
    output="$(java -cp "${GRIDSS_JAR}" gridss.CallVariants --version 2>&1)"
    rc=$?

    if [[ "${output}" != "${expected}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s> rc=%s\n' \
            "${expected}" "${output}" "${rc}" >&2
        return 1
    fi
    if (( rc > 1 )); then
        printf 'FAIL: version query exited unexpectedly with %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact GRIDSS version: %s\n' "${output}"
}

test_gridsstools_extract_fragments() {
    local subdir in_sam in_bam out_bam names_file out_sam names output rc count

    if ! command -v gridsstools >/dev/null 2>&1; then
        printf 'FAIL: gridsstools not found on PATH\n' >&2
        return 1
    fi
    if ! command -v samtools >/dev/null 2>&1; then
        printf 'FAIL: samtools not found on PATH\n' >&2
        return 1
    fi

    subdir="${WORK_DIR}/extract"
    mkdir -p "${subdir}"
    in_sam="${subdir}/input.sam"
    in_bam="${subdir}/input.bam"
    out_bam="${subdir}/filtered.bam"
    names_file="${subdir}/readnames.txt"
    out_sam="${subdir}/filtered.sam"

    printf '@HD\tVN:1.6\tSO:coordinate\n@SQ\tSN:chr1\tLN:100\nr1\t0\tchr1\t1\t60\t10M\t*\t0\t0\tACGTACGTAC\tIIIIIIIIII\nr2\t0\tchr1\t21\t60\t10M\t*\t0\t0\tACGTACGTAC\tIIIIIIIIII\n' > "${in_sam}"

    if ! samtools view -b -o "${in_bam}" "${in_sam}"; then
        printf 'FAIL: unable to create fixture BAM\n' >&2
        return 1
    fi

    count="$(samtools view -c "${in_bam}")"
    if [[ "${count}" != "2" ]]; then
        printf 'FAIL: fixture BAM record count mismatch: expected=<2> actual=<%s>\n' \
            "${count}" >&2
        return 1
    fi

    printf 'r1\n' > "${names_file}"

    output="$(gridsstools extractFragmentsToBam -o "${out_bam}" \
        "${names_file}" "${in_bam}" 2>&1)"
    rc=$?
    if (( rc != 0 )); then
        printf 'FAIL: gridsstools extractFragmentsToBam exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if ! samtools view -o "${out_sam}" "${out_bam}"; then
        printf 'FAIL: unable to read filtered BAM output\n' >&2
        return 1
    fi

    count="$(samtools view -c "${out_bam}")"
    names="$(cut -f1 "${out_sam}")"
    if [[ "${count}" != "1" || "${names}" != "r1" ]]; then
        printf 'FAIL: filtered BAM mismatch: expected count=<1> name=<r1> actual count=<%s> names=<%s>\n' \
            "${count}" "${names}" >&2
        return 1
    fi

    printf 'PASS: gridsstools extractFragmentsToBam retained only requested read r1\n'
}

test_prepare_reference() {
    local subdir ref dict output rc

    if ! command -v java >/dev/null 2>&1; then
        printf 'FAIL: java not found on PATH\n' >&2
        return 1
    fi
    if ! command -v samtools >/dev/null 2>&1; then
        printf 'FAIL: samtools not found on PATH\n' >&2
        return 1
    fi
    if [[ -z "${GRIDSS_JAR:-}" || ! -f "${GRIDSS_JAR}" ]]; then
        printf 'FAIL: GRIDSS_JAR is not set or missing: %s\n' \
            "${GRIDSS_JAR:-<unset>}" >&2
        return 1
    fi

    subdir="${WORK_DIR}/prepare"
    mkdir -p "${subdir}"
    ref="${subdir}/reference.fa"
    dict="${ref}.dict"

    printf '>chr1\nACGTACGTACACGTACGTACACGTACGTACACGTACGTACACGTACGTACACGTACGTACACGTACGTACACGTACGTACACGTACGTACACGTACGTAC\n' > "${ref}"

    if ! samtools faidx "${ref}"; then
        printf 'FAIL: unable to index fixture reference FASTA\n' >&2
        return 1
    fi

    output="$(java -Xmx512m -cp "${GRIDSS_JAR}" gridss.PrepareReference \
        REFERENCE_SEQUENCE="${ref}" \
        CREATE_SEQUENCE_DICTIONARY=true \
        CREATE_GRIDSS_REFERENCE_CACHE=false \
        CREATE_BWA_INDEX_IMAGE=false 2>&1)"
    rc=$?
    if (( rc != 0 )); then
        printf 'FAIL: gridss.PrepareReference exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -s "${dict}" ]]; then
        printf 'FAIL: sequence dictionary not created at %s\n' "${dict}" >&2
        return 1
    fi
    if ! grep -Eq '^@SQ[[:space:]]+SN:chr1[[:space:]]+LN:100' "${dict}"; then
        printf 'FAIL: sequence dictionary missing chr1/100 entry:\n%s\n' \
            "$(cat "${dict}")" >&2
        return 1
    fi

    printf 'PASS: gridss.PrepareReference created chr1 dictionary entry\n'
}

main() {
    local failures=0

    WORK_DIR="$(mktemp -d)" || {
        printf 'FAIL: unable to create temporary directory\n' >&2
        return 1
    }

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_gridsstools_extract_fragments; then
        failures=$((failures + 1))
    fi
    if ! test_prepare_reference; then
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
