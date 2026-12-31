#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WORK_DIR=""
GENOME_DIR=""
OUT_DIR=""
READS_FASTQ=""
GENOME_SEQ="ACGTACGTAGCTAGCTAGCGATCGATCGTAGCTACGTTAGCATCGATCGTAGCTAGCTAGCGATCGTACGATCGATCGATCGTAGCTAGCATCGATCGTAGCTAGCATCGATCGATCGTAGCTAGCTAGCATCGATCGTAGCATCGATCGTAGCTAGCATCGATCGTAGCTAGCATCG"

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local output rc first_line

    if ! command -v bismark >/dev/null 2>&1; then
        printf 'FAIL: bismark binary not found in PATH\n' >&2
        return 1
    fi

    if output="$(bismark --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: bismark --version exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    first_line="${output%%$'\n'*}"
    if [[ "${first_line}" != "Bismark Version: v${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<Bismark Version: v%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${first_line}" >&2
        return 1
    fi

    printf 'PASS: exact bismark version: %s\n' "${EXPECTED_VERSION}"
}

setup_fixtures() {
    WORK_DIR="$(mktemp -d)" || return 1
    GENOME_DIR="${WORK_DIR}/genome"
    OUT_DIR="${WORK_DIR}/out"
    READS_FASTQ="${WORK_DIR}/reads.fastq"

    mkdir -p "${GENOME_DIR}" "${OUT_DIR}" || return 1

    cat > "${GENOME_DIR}/tiny.fa" <<EOF
>chr1
${GENOME_SEQ}
EOF

    cat > "${READS_FASTQ}" <<'EOF'
@r1
ATGTATGTAGTTAGTTAGTGATTGATTGTAGTTATGTTAGTATTGATT
+
IIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIII
@r2
ACGTATGTAGTTAGTTAGTGATTGATTGTAGTTATGTTAGTATTGATT
+
IIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIII
EOF
}

test_genome_preparation() {
    local output rc ct_dir ga_dir ct_fasta ga_fasta comp
    local ct_header="" ga_header="" ct_seq="" ga_seq=""
    local ct_expected ga_expected

    if output="$(cd "${WORK_DIR}" && bismark prepare --verbose --genomic_composition "${GENOME_DIR}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: bismark prepare exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    ct_dir="${GENOME_DIR}/Bisulfite_Genome/CT_conversion"
    ga_dir="${GENOME_DIR}/Bisulfite_Genome/GA_conversion"
    ct_fasta="${ct_dir}/genome_mfa.CT_conversion.fa"
    ga_fasta="${ga_dir}/genome_mfa.GA_conversion.fa"
    comp="${GENOME_DIR}/genomic_nucleotide_frequencies.txt"

    if [[ ! -s "${ct_dir}/BS_CT.1.bt2" || ! -s "${ga_dir}/BS_GA.1.bt2" ]]; then
        printf 'FAIL: Bowtie 2 bisulfite index files missing under %s\n' \
            "${GENOME_DIR}" >&2
        return 1
    fi
    if [[ ! -s "${ct_fasta}" || ! -s "${ga_fasta}" || ! -s "${comp}" ]]; then
        printf 'FAIL: converted FASTA or genomic composition output missing\n' >&2
        return 1
    fi

    {
        IFS= read -r ct_header
        IFS= read -r ct_seq
    } < "${ct_fasta}"
    {
        IFS= read -r ga_header
        IFS= read -r ga_seq
    } < "${ga_fasta}"

    ct_expected="${GENOME_SEQ//C/T}"
    ga_expected="${GENOME_SEQ//G/A}"
    if [[ "${ct_header}" != ">chr1_CT_converted" || "${ct_seq}" != "${ct_expected}" ]]; then
        printf 'FAIL: C->T conversion output mismatch\n' >&2
        return 1
    fi
    if [[ "${ga_header}" != ">chr1_GA_converted" || "${ga_seq}" != "${ga_expected}" ]]; then
        printf 'FAIL: G->A conversion output mismatch\n' >&2
        return 1
    fi

    if ! grep -Fqx $'C\t44' "${comp}" || ! grep -Fqx $'G\t46' "${comp}"; then
        printf 'FAIL: genomic composition counts unexpected in %s\n' "${comp}" >&2
        return 1
    fi

    printf 'PASS: genome preparation built CT/GA genomes and Bowtie 2 indices\n'
}

test_alignment_and_extraction() {
    local output rc bam report cpg_context cpg_report split_report
    local first_line

    if output="$(cd "${WORK_DIR}" && bismark --genome "${GENOME_DIR}" --output_dir "${OUT_DIR}" "${READS_FASTQ}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: bismark alignment exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    bam="${OUT_DIR}/reads_bismark_bt2.bam"
    report="${OUT_DIR}/reads_bismark_bt2_SE_report.txt"
    if [[ ! -s "${bam}" || ! -s "${report}" ]]; then
        printf 'FAIL: alignment did not produce BAM and SE report\n' >&2
        return 1
    fi

    if ! grep -Eq "^Sequences analysed in total:[[:space:]]+2$" "${report}"; then
        printf 'FAIL: alignment report sequence count is not 2\n' >&2
        return 1
    fi
    if ! grep -Eq "^Number of alignments with a unique best hit from the different alignments:[[:space:]]+2$" "${report}"; then
        printf 'FAIL: alignment report unique-best count is not 2\n' >&2
        return 1
    fi
    if ! grep -Eq "^Mapping efficiency:[[:space:]]+100\\.0%$" "${report}"; then
        printf 'FAIL: alignment report mapping efficiency is not 100.0%%\n' >&2
        return 1
    fi
    if ! grep -Eq "^Total number of C's analysed:[[:space:]]+24$" "${report}"; then
        printf 'FAIL: alignment report analysed C count is not 24\n' >&2
        return 1
    fi
    if ! grep -Eq "^Total methylated C's in CpG context:[[:space:]]+1$" "${report}"; then
        printf 'FAIL: alignment report methylated CpG count is not 1\n' >&2
        return 1
    fi
    if ! grep -Eq "^Total unmethylated C's in CpG context:[[:space:]]+15$" "${report}"; then
        printf 'FAIL: alignment report unmethylated CpG count is not 15\n' >&2
        return 1
    fi

    if output="$(cd "${OUT_DIR}" && bismark extract --bedGraph --cytosine_report --genome_folder "${GENOME_DIR}" reads_bismark_bt2.bam 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: bismark extract exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    cpg_context="${OUT_DIR}/CpG_OT_reads_bismark_bt2.txt"
    cpg_report="${OUT_DIR}/reads_bismark_bt2.CpG_report.txt"
    split_report="${OUT_DIR}/reads_bismark_bt2_splitting_report.txt"
    if [[ ! -s "${cpg_context}" || ! -s "${cpg_report}" || ! -s "${split_report}" ]]; then
        printf 'FAIL: extractor outputs are missing\n' >&2
        return 1
    fi

    IFS= read -r first_line < "${cpg_context}"
    if [[ "${first_line}" != "Bismark methylation extractor version v${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: extractor header mismatch: expected=<Bismark methylation extractor version v%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${first_line}" >&2
        return 1
    fi

    if ! grep -Eq '^r2[[:space:]]+[+-][[:space:]]+chr1[[:space:]]+2[[:space:]]+Z$' "${cpg_context}"; then
        printf 'FAIL: methylated CpG call (r2 chr1:2 Z) missing\n' >&2
        return 1
    fi
    if ! grep -Eq '^r1[[:space:]]+[+-][[:space:]]+chr1[[:space:]]+6[[:space:]]+z$' "${cpg_context}"; then
        printf 'FAIL: unmethylated CpG call (r1 chr1:6 z) missing\n' >&2
        return 1
    fi
    if ! grep -Eq '^chr1[[:space:]]+2[[:space:]]+\+[[:space:]]+1[[:space:]]+1[[:space:]]+CG[[:space:]]+CGT$' "${cpg_report}"; then
        printf 'FAIL: genome-wide cytosine report lacks expected chr1:2 CpG entry\n' >&2
        return 1
    fi

    if ! grep -Eq "^Total number of C's analysed:[[:space:]]+24$" "${split_report}" || \
       ! grep -Eq "^Total methylated C's in CpG context:[[:space:]]+1$" "${split_report}" || \
       ! grep -Eq "^Total C to T conversions in CpG context:[[:space:]]+15$" "${split_report}"; then
        printf 'FAIL: extractor splitting report counts unexpected\n' >&2
        return 1
    fi

    printf 'PASS: alignment and methylation extraction produced expected calls\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi

    if ! setup_fixtures; then
        printf 'FAIL: could not create test fixtures\n' >&2
        failures=$((failures + 1))
    else
        if ! test_genome_preparation; then
            failures=$((failures + 1))
        fi
        if ! test_alignment_and_extraction; then
            failures=$((failures + 1))
        fi
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
