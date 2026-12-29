#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

ABYSS_BIN="ABYSS"
ABYSS_PE_BIN="abyss-pe"
ABYSS_FAC_BIN="abyss-fac"
GENOME="AAGCCCAATAAACCACTCTGACTGGCCGAATAGGGATATAGGCAACGACATGTGCGGCGACCCTTGCGACAGTGACGCTTTCGCCGTTGCCTAAACCTATTTGAAGGAGTCTAGCAGCCGCAGTAAGGCACAATACCTCGTCCGTGTTACCAGACCAAACAAGACGTCCTCTTCAATGTTTAAATGACCCTCTCGTCATAAAACCTTTCTACTATGTGTTCCGCAAGAATCAACAACTAC"
GENOME_RC="GTAGTTGTTGATTCTTGCGGAACACATAGTAGAAAGGTTTTATGACGAGAGGGTCATTTAAACATTGAAGAGGACGTCTTGTTTGGTCTGGTAACACGGACGAGGTATTGTGCCTTACTGCGGCTGCTAGACTCCTTCAAATAGGTTTAGGCAACGGCGAAAGCGTCACTGTCGCAAGGGTCGCCGCACATGTCGTTGCCTATATCCCTATTCGGCCAGTCAGAGTGGTTTATTGGGCTT"
GENOME_LEN="${#GENOME}"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

first_line() {
    local line
    while IFS= read -r line; do
        if [[ -n "${line}" ]]; then
            printf '%s' "${line}"
            return 0
        fi
    done <<< "$1"
    return 1
}

ensure_work_dir() {
    if [[ -z "${WORK_DIR}" ]]; then
        WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/abyss-test.XXXXXX")"
    fi
}

create_reads() {
    local reads="$1" i

    : > "${reads}"
    for ((i = 0; i <= GENOME_LEN - 75; i += 5)); do
        printf '>read_%d\n%s\n' "${i}" "${GENOME:i:75}"
    done >> "${reads}"
}

test_version() {
    local tool output reported reported_version rc

    for tool in "${ABYSS_BIN}" "${ABYSS_PE_BIN}" "${ABYSS_FAC_BIN}"; do
        if ! command -v "${tool}" >/dev/null 2>&1; then
            printf 'FAIL: binary not found in PATH: %s\n' "${tool}" >&2
            return 1
        fi
    done

    if output="$("${ABYSS_PE_BIN}" version 2>/dev/null)"; then
        :
    else
        rc=$?
        printf 'FAIL: %s version exited %s: %s\n' \
            "${ABYSS_PE_BIN}" "${rc}" "${output}" >&2
        return 1
    fi
    reported="$(first_line "${output}")"
    if [[ "${reported}" != "${ABYSS_PE_BIN} (ABySS) ${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: %s version mismatch: expected=<%s (ABySS) %s> actual=<%s>\n' \
            "${ABYSS_PE_BIN}" "${ABYSS_PE_BIN}" "${EXPECTED_VERSION}" "${reported}" >&2
        return 1
    fi
    reported_version="${reported##* }"
    if [[ "${reported_version}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: %s version <%s> does not equal EXPECTED_VERSION <%s>\n' \
            "${ABYSS_PE_BIN}" "${reported_version}" "${EXPECTED_VERSION}" >&2
        return 1
    fi

    if output="$("${ABYSS_BIN}" --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: %s --version exited %s: %s\n' \
            "${ABYSS_BIN}" "${rc}" "${output}" >&2
        return 1
    fi
    reported="$(first_line "${output}")"
    if [[ "${reported}" != "${ABYSS_BIN} (ABySS) ${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: %s --version mismatch: expected=<%s (ABySS) %s> actual=<%s>\n' \
            "${ABYSS_BIN}" "${ABYSS_BIN}" "${EXPECTED_VERSION}" "${reported}" >&2
        return 1
    fi
    reported_version="${reported##* }"
    if [[ "${reported_version}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: %s version <%s> does not equal EXPECTED_VERSION <%s>\n' \
            "${ABYSS_BIN}" "${reported_version}" "${EXPECTED_VERSION}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${reported}"
}

test_core_assembly() {
    local reads contigs log rc contig_seq

    ensure_work_dir
    reads="${WORK_DIR}/reads.fa"
    contigs="${WORK_DIR}/contigs.fa"
    log="${WORK_DIR}/abyss.log"
    create_reads "${reads}"

    if "${ABYSS_BIN}" -k25 -e0 -E0 -b0 \
            -o "${contigs}" "${reads}" > "${log}" 2>&1; then
        :
    else
        rc=$?
        printf 'FAIL: %s assembly exited %s:\n' "${ABYSS_BIN}" "${rc}" >&2
        cat "${log}" >&2
        return 1
    fi

    if [[ ! -s "${contigs}" ]]; then
        printf 'FAIL: %s did not produce a non-empty contig file\n' \
            "${ABYSS_BIN}" >&2
        cat "${log}" >&2
        return 1
    fi

    if ! grep -q '^>' "${contigs}"; then
        printf 'FAIL: contig file has no FASTA header\n' >&2
        return 1
    fi

    contig_seq="$(grep -v '^>' "${contigs}" | tr -d '\n\r')"
    if [[ "${contig_seq}" != "${GENOME}" && "${contig_seq}" != "${GENOME_RC}" ]]; then
        printf 'FAIL: assembled sequence does not match the synthetic genome\n' >&2
        printf '  expected length: %s\n' "${GENOME_LEN}" >&2
        printf '  actual length:   %s\n' "${#contig_seq}" >&2
        printf '  actual sequence: %s\n' "${contig_seq}" >&2
        return 1
    fi

    printf 'PASS: assembled synthetic genome into one exact contig of %s bp\n' \
        "${GENOME_LEN}"
}

test_fac_stats() {
    local contigs fac_out fac_line rc
    local f_n f_nmin f_l50 f_min f_n75 f_n50 f_n25 f_esize f_max f_sum f_name header

    ensure_work_dir
    contigs="${WORK_DIR}/contigs.fa"

    if [[ ! -s "${contigs}" ]]; then
        printf 'FAIL: contig file from assembly is missing: %s\n' "${contigs}" >&2
        return 1
    fi

    if fac_out="$("${ABYSS_FAC_BIN}" -s 1 "${contigs}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: %s exited %s: %s\n' \
            "${ABYSS_FAC_BIN}" "${rc}" "${fac_out}" >&2
        return 1
    fi

    fac_line="${fac_out#*$'\n'}"
    fac_line="${fac_line%%$'\n'*}"
    {
        IFS=$'\t' read -r header
        IFS=$'\t' read -r f_n f_nmin f_l50 f_min f_n75 f_n50 f_n25 \
            f_esize f_max f_sum f_name
    } <<< "${fac_out}"

    if [[ "${f_n}" != "1" || "${f_nmin}" != "1" ||
          "${f_max}" != "${GENOME_LEN}" || "${f_sum}" != "${GENOME_LEN}" ]]; then
        printf 'FAIL: %s stats mismatch: expected n=1 n:1=1 max=%s sum=%s\n' \
            "${ABYSS_FAC_BIN}" "${GENOME_LEN}" "${GENOME_LEN}" >&2
        printf '  actual line: <%s>\n' "${fac_line}" >&2
        return 1
    fi

    printf 'PASS: abyss-fac reported n=1 max=%s sum=%s\n' "${f_max}" "${f_sum}"
}

test_abyss_pe_pipeline() {
    local pe_dir log contigs contig_seq rc

    ensure_work_dir
    pe_dir="${WORK_DIR}/pe"
    mkdir -p "${pe_dir}"
    create_reads "${pe_dir}/reads.fa"
    log="${pe_dir}/abyss-pe.log"
    contigs="${pe_dir}/test-contigs.fa"

    if (cd "${pe_dir}" && \
            OMPI_ALLOW_RUN_AS_ROOT=1 OMPI_ALLOW_RUN_AS_ROOT_CONFIRM=1 \
            "${ABYSS_PE_BIN}" np=1 k=25 e=0 E=0 b=0 name=test se=reads.fa contigs stats) \
            > "${log}" 2>&1; then
        :
    else
        rc=$?
        printf 'FAIL: %s pipeline exited %s:\n' "${ABYSS_PE_BIN}" "${rc}" >&2
        cat "${log}" >&2
        return 1
    fi

    if [[ ! -s "${contigs}" ]]; then
        printf 'FAIL: %s pipeline did not produce %s\n' \
            "${ABYSS_PE_BIN}" "${contigs}" >&2
        cat "${log}" >&2
        return 1
    fi

    if ! grep -q '^>' "${contigs}"; then
        printf 'FAIL: %s contig file has no FASTA header\n' \
            "${ABYSS_PE_BIN}" >&2
        return 1
    fi

    contig_seq="$(grep -v '^>' "${contigs}" | tr -d '\n\r')"
    if [[ "${contig_seq}" != "${GENOME}" && "${contig_seq}" != "${GENOME_RC}" ]]; then
        printf 'FAIL: %s contigs do not match the synthetic genome\n' \
            "${ABYSS_PE_BIN}" >&2
        printf '  expected length: %s\n' "${GENOME_LEN}" >&2
        printf '  actual length:   %s\n' "${#contig_seq}" >&2
        printf '  actual sequence: %s\n' "${contig_seq}" >&2
        return 1
    fi

    if [[ ! -s "${pe_dir}/test-stats.tab" ]]; then
        printf 'FAIL: %s pipeline did not produce stats table\n' \
            "${ABYSS_PE_BIN}" >&2
        cat "${log}" >&2
        return 1
    fi

    printf 'PASS: %s pipeline assembled synthetic genome and produced stats\n' \
        "${ABYSS_PE_BIN}"
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_core_assembly; then
        failures=$((failures + 1))
    fi
    if ! test_fac_stats; then
        failures=$((failures + 1))
    fi
    if ! test_abyss_pe_pipeline; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
