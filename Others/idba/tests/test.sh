#!/bin/bash
# KunpengTest: version-evidence=upstream
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_installed_binaries() {
    local bin

    for bin in idba idba_ud idba_hybrid idba_tran fq2fa filterfa raw_n50 \
        split_scaffold sim_reads sim_reads_tran parallel_blat \
        validate_contigs_blat; do
        if ! command -v "${bin}" >/dev/null 2>&1; then
            printf 'FAIL: required binary not found on PATH: %s\n' "${bin}" >&2
            return 1
        fi
    done

    printf 'PASS: all installed IDBA binaries are present on PATH\n'
}

test_fq2fa() {
    local input="${WORK_DIR}/reads.fq"
    local output="${WORK_DIR}/reads.fa"
    local expected actual rc

    printf '@read1\nACGTACGT\n+\nIIIIIIII\n@read2\nTTTTGGGG\n+\nJJJJJJJJ\n' > "${input}"

    if actual="$(fq2fa "${input}" "${output}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: fq2fa exited %s: %s\n' "${rc}" "${actual}" >&2
        return 1
    fi

    if [[ ! -s "${output}" ]]; then
        printf 'FAIL: fq2fa did not create a non-empty output file\n' >&2
        return 1
    fi

    actual="$(< "${output}")"
    expected=$'>read1\nACGTACGT\n>read2\nTTTTGGGG'
    if [[ "${actual}" != "${expected}" ]]; then
        printf 'FAIL: fq2fa output mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${actual}" >&2
        return 1
    fi

    printf 'PASS: fq2fa converts FASTQ records to exact FASTA output\n'
}

test_sim_reads() {
    local ref="${WORK_DIR}/sim_ref.fa"
    local reads="${WORK_DIR}/sim_reads.fa"
    local ref_seq='CGCTCAATCAAGTCTTGAAGTTTATACGATGTGCTTCGAGCCAACTCGGCAGCGTTGTACACACATCCGCAAATGACATTCGTCCGTTTCCGTAACAGACTGTTTACACCTGTATGCCGAAGGTAAAAAGTGCAATAGTATACTCGCCATCTTCAAAAAGGCCTGGCGACGGGTAACCTTAGATACATCGTTAGTCGTGCTTAAAAGGAAGAAACCGTATGCTCTCGTAGCACCAAACGCCCTGGTCACCAATTACCCCACGTGGAGACACTATTATAATTCCGTGGACCACATCCTGAAGCTTTAGAACCACAACGCCCCAGGAAAACCATGTCTCCATCGAAGAACACAGGAAACATATGTATAGATCGCTTTCGCTTATCGGAGAAGACAGGTGCGTAGGCACCCAAATTAGTCGTTTGAAAAAGTCTAGGAAGATTCAAGTCATTAATGGCCTCCAGGGGGTAGACGGGTGGATAGTTCATCCTAATATTTGAATGGTTGTTGCTCAGTCGTTCGCACTCTGATGAACCCCCGCTCCATATGCCATCGTGAGGTTAGCCTTTCTATCATCGACACTTTCAGGGGATGGCCTGAATAATAACTTTCATGGCCCCGGGTCGTCGCACTGGGCGGAGAGGTACACATGCGTCGAGCCGGCCGAGTGTTGTCATTTTTATCTACTCCGGAGGAAACCGCTATCGTGACACCAGAAACTCGGTCGCCTCAAGACTAGATGCGTCACTGGGCCACTCTTTTGCAGCTCGCTATATTCCTGTCGCCCCACGAGCGCGTTTGGTACCTGGAGACAAGGTACTCACAGGCGTGTAATACGATTCCCTGGTTGATCGCATCCTCCGATGACCTACTATCCTATGGGGTTCATGCACCATGTAACCGCTCCGTCTGGAACGCTTCGATCCACAGACGAGTACAGGCGATCACTGCCGCGCATGTATCCCTCCCTCATTCCGCCACCGCATGAAACCGTGTGCACGAA'
    local output rc line current_seq rc_ref i count distinct
    local -a read_seqs=()
    local -A seen=()

    printf '>reference\n%s\n' "${ref_seq}" > "${ref}"

    if output="$(sim_reads --depth 30 --read_length 100 --error_rate 0 \
        "${ref}" "${reads}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: sim_reads exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != *"bases of references = 1000"* ]]; then
        printf 'FAIL: sim_reads did not report 1000 reference bases: %s\n' \
            "${output}" >&2
        return 1
    fi

    if [[ "${output}" != *"number of reads = 300"* ]]; then
        printf 'FAIL: sim_reads did not report 300 reads: %s\n' \
            "${output}" >&2
        return 1
    fi

    if [[ ! -s "${reads}" ]]; then
        printf 'FAIL: sim_reads did not create a non-empty reads file\n' >&2
        return 1
    fi

    current_seq=""
    while IFS= read -r line || [[ -n "${line}" ]]; do
        if [[ "${line}" == ">"* ]]; then
            if [[ -n "${current_seq}" ]]; then
                read_seqs+=("${current_seq}")
            fi
            current_seq=""
        else
            current_seq+="${line}"
        fi
    done < "${reads}"
    if [[ -n "${current_seq}" ]]; then
        read_seqs+=("${current_seq}")
    fi

    count=${#read_seqs[@]}
    if [[ "${count}" != "300" ]]; then
        printf 'FAIL: sim_reads wrote %s records, expected 300\n' "${count}" >&2
        return 1
    fi

    rc_ref=""
    for ((i = ${#ref_seq} - 1; i >= 0; i--)); do
        case "${ref_seq:i:1}" in
            A) rc_ref+="T" ;;
            C) rc_ref+="G" ;;
            G) rc_ref+="C" ;;
            T) rc_ref+="A" ;;
            *) rc_ref+="N" ;;
        esac
    done

    local seq
    for seq in "${read_seqs[@]}"; do
        if [[ ${#seq} -ne 100 ]]; then
            printf 'FAIL: simulated read has length %s, expected 100: %s\n' \
                "${#seq}" "${seq}" >&2
            return 1
        fi
        if [[ "${ref_seq}" != *"${seq}"* && "${rc_ref}" != *"${seq}"* ]]; then
            printf 'FAIL: simulated read is neither a reference substring nor its reverse complement: %s\n' \
                "${seq}" >&2
            return 1
        fi
        seen["${seq}"]=1
    done

    distinct=${#seen[@]}
    if (( distinct < 100 )); then
        printf 'FAIL: simulated reads lack diversity: %s distinct sequences among 300\n' \
            "${distinct}" >&2
        return 1
    fi

    printf 'PASS: sim_reads writes 300 diverse 100-bp reference-derived reads (%s distinct)\n' \
        "${distinct}"
}

test_idba_ud_assembly() {
    local ref="${WORK_DIR}/assembly_ref.fa"
    local reads="${WORK_DIR}/assembly_reads.fa"
    local outdir="${WORK_DIR}/idba_out"
    local contig_file="${outdir}/contig.fa"
    local ref_seq
    local output rc offset line current_seq
    local contig_count total longest longest_seq
    local mid='GATAGTTCATCCTAATATTTGAATGGTTGTTGCTCAGTCGTTCGCACTCT'
    local mid_rc='AGAGTGCGAACGACTGAGCAACAACCATTCAAATATTAGGATGAACTATC'

    ref_seq='CGCTCAATCAAGTCTTGAAGTTTATACGATGTGCTTCGAGCCAACTCGGCAGCGTTGTACACACATCCGCAAATGACATTCGTCCGTTTCCGTAACAGACTGTTTACACCTGTATGCCGAAGGTAAAAAGTGCAATAGTATACTCGCCATCTTCAAAAAGGCCTGGCGACGGGTAACCTTAGATACATCGTTAGTCGTGCTTAAAAGGAAGAAACCGTATGCTCTCGTAGCACCAAACGCCCTGGTCACCAATTACCCCACGTGGAGACACTATTATAATTCCGTGGACCACATCCTGAAGCTTTAGAACCACAACGCCCCAGGAAAACCATGTCTCCATCGAAGAACACAGGAAACATATGTATAGATCGCTTTCGCTTATCGGAGAAGACAGGTGCGTAGGCACCCAAATTAGTCGTTTGAAAAAGTCTAGGAAGATTCAAGTCATTAATGGCCTCCAGGGGGTAGACGGGTGGATAGTTCATCCTAATATTTGAATGGTTGTTGCTCAGTCGTTCGCACTCTGATGAACCCCCGCTCCATATGCCATCGTGAGGTTAGCCTTTCTATCATCGACACTTTCAGGGGATGGCCTGAATAATAACTTTCATGGCCCCGGGTCGTCGCACTGGGCGGAGAGGTACACATGCGTCGAGCCGGCCGAGTGTTGTCATTTTTATCTACTCCGGAGGAAACCGCTATCGTGACACCAGAAACTCGGTCGCCTCAAGACTAGATGCGTCACTGGGCCACTCTTTTGCAGCTCGCTATATTCCTGTCGCCCCACGAGCGCGTTTGGTACCTGGAGACAAGGTACTCACAGGCGTGTAATACGATTCCCTGGTTGATCGCATCCTCCGATGACCTACTATCCTATGGGGTTCATGCACCATGTAACCGCTCCGTCTGGAACGCTTCGATCCACAGACGAGTACAGGCGATCACTGCCGCGCATGTATCCCTCCCTCATTCCGCCACCGCATGAAACCGTGTGCACGAA'

    printf '>reference\n%s\n' "${ref_seq}" > "${ref}"
    : > "${reads}"
    for ((offset = 0; offset <= 900; offset += 3)); do
        printf '>read_%d\n%s\n' "${offset}" "${ref_seq:offset:100}" >> "${reads}"
    done

    if output="$(idba_ud -r "${reads}" -o "${outdir}" \
        --mink 20 --maxk 40 --step 20 --min_contig 100 --num_threads 2 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: idba_ud exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -s "${contig_file}" ]]; then
        printf 'FAIL: idba_ud did not produce a non-empty contig.fa\n' >&2
        return 1
    fi

    if [[ ! -f "${outdir}/end" ]]; then
        printf 'FAIL: idba_ud did not create completion marker end\n' >&2
        return 1
    fi

    contig_count=0
    total=0
    longest=0
    longest_seq=""
    current_seq=""
    while IFS= read -r line || [[ -n "${line}" ]]; do
        if [[ "${line}" == ">"* ]]; then
            if [[ -n "${current_seq}" ]]; then
                contig_count=$((contig_count + 1))
                total=$((total + ${#current_seq}))
                if (( ${#current_seq} > longest )); then
                    longest=${#current_seq}
                    longest_seq="${current_seq}"
                fi
            fi
            current_seq=""
        else
            current_seq+="${line}"
        fi
    done < "${contig_file}"
    if [[ -n "${current_seq}" ]]; then
        contig_count=$((contig_count + 1))
        total=$((total + ${#current_seq}))
        if (( ${#current_seq} > longest )); then
            longest=${#current_seq}
            longest_seq="${current_seq}"
        fi
    fi

    if (( contig_count == 0 )); then
        printf 'FAIL: contig.fa contains no contig records\n' >&2
        return 1
    fi

    if (( longest < 800 )); then
        printf 'FAIL: longest contig is %s bp, expected at least 800 bp\n' \
            "${longest}" >&2
        return 1
    fi

    if [[ "${longest_seq}" != *"${mid}"* && "${longest_seq}" != *"${mid_rc}"* ]]; then
        printf 'FAIL: longest contig does not contain the reference central marker\n' >&2
        return 1
    fi

    if (( total > 3000 )); then
        printf 'FAIL: assembled contig bases %s is implausibly large for a 1000-bp reference\n' \
            "${total}" >&2
        return 1
    fi

    if (( contig_count > 20 )); then
        printf 'FAIL: contig count %s is implausibly high for a single 1000-bp reference\n' \
            "${contig_count}" >&2
        return 1
    fi

    printf 'PASS: idba_ud assembles a long reference-spanning contig (%s bp longest, %s contigs, %s bases)\n' \
        "${longest}" "${contig_count}" "${total}"
}

test_error_paths() {
    local output rc
    local bad_out="${WORK_DIR}/bad_out"

    if output="$(fq2fa 2>&1)"; then
        printf 'FAIL: fq2fa succeeded without required input arguments\n' >&2
        return 1
    else
        rc=$?
    fi
    if [[ "${output}" != *"not enough parameters"* ]]; then
        printf 'FAIL: fq2fa error output missing expected diagnostic (rc=%s): %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if output="$(idba_ud -r "${WORK_DIR}/missing_reads.fa" -o "${bad_out}" \
        --mink 40 --maxk 20 2>&1)"; then
        printf 'FAIL: idba_ud accepted invalid --mink/--maxk ordering\n' >&2
        return 1
    else
        rc=$?
    fi
    if [[ "${output}" != *"mink is larger than maxk"* ]]; then
        printf 'FAIL: idba_ud error output missing expected diagnostic (rc=%s): %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi
    if [[ -d "${bad_out}" ]]; then
        printf 'FAIL: idba_ud created output directory for invalid options\n' >&2
        return 1
    fi

    printf 'PASS: CLI tools reject invalid invocations with non-zero status\n'
}

main() {
    local failures=0

    WORK_DIR="$(mktemp -d)"

    if ! test_installed_binaries; then
        failures=$((failures + 1))
    fi
    if ! test_fq2fa; then
        failures=$((failures + 1))
    fi
    if ! test_sim_reads; then
        failures=$((failures + 1))
    fi
    if ! test_idba_ud_assembly; then
        failures=$((failures + 1))
    fi
    if ! test_error_paths; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
