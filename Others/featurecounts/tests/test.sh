#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="rustqc"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local output first_line version_token rc

    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${BINARY}" >&2
        return 1
    fi

    if output="$("${BINARY}" --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: version command exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    first_line="${output%%$'\n'*}"
    if [[ "${first_line}" =~ ^rustqc[[:space:]]+([^[:space:]]+) ]]; then
        version_token="${BASH_REMATCH[1]}"
    else
        printf 'FAIL: unexpected version output format: %s\n' \
            "${first_line}" >&2
        return 1
    fi

    if [[ "${version_token}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${version_token}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${version_token}"
}

test_featurecounts_counting() {
    local rc log counts_file summary_file biotype_file
    local geneid chrom start end strand length count
    local gene_row="" status value assigned="" no_features=""
    local biotype_name biotype_value protein_coding_count=""

    if ! WORK_DIR="$(mktemp -d)"; then
        printf 'FAIL: unable to create temporary directory\n' >&2
        return 1
    fi

    cat > "${WORK_DIR}/genes.gtf" <<'EOF'
chr1	test	gene	1	100	.	+	.	gene_id "GENE_A"; gene_name "GENE_A"; gene_biotype "protein_coding";
chr1	test	exon	1	100	.	+	.	gene_id "GENE_A"; gene_name "GENE_A"; gene_biotype "protein_coding"; exon_number "1";
EOF

    cat > "${WORK_DIR}/sample.sam" <<'EOF'
@HD	VN:1.6	SO:coordinate
@SQ	SN:chr1	LN:1000
read1	0	chr1	10	60	20M	*	0	0	ACGTACGTACGTACGTACGT	IIIIIIIIIIIIIIIIIIII	NH:i:1
read2	0	chr1	50	60	20M	*	0	0	ACGTACGTACGTACGTACGT	IIIIIIIIIIIIIIIIIIII	NH:i:1
read3	0	chr1	200	60	20M	*	0	0	ACGTACGTACGTACGTACGT	IIIIIIIIIIIIIIIIIIII	NH:i:1
EOF

    if ! mkdir -p "${WORK_DIR}/out"; then
        printf 'FAIL: unable to create output directory\n' >&2
        return 1
    fi

    if "${BINARY}" rna "${WORK_DIR}/sample.sam" \
        --gtf "${WORK_DIR}/genes.gtf" \
        --tools featurecounts \
        --outdir "${WORK_DIR}/out" >"${WORK_DIR}/rustqc.log" 2>&1; then
        :
    else
        rc=$?
        log="$(<"${WORK_DIR}/rustqc.log")"
        printf 'FAIL: featureCounts run exited %s: %s\n' "${rc}" "${log}" >&2
        return 1
    fi

    counts_file="${WORK_DIR}/out/featurecounts/sample.featureCounts.tsv"
    summary_file="${WORK_DIR}/out/featurecounts/sample.featureCounts.tsv.summary"
    biotype_file="${WORK_DIR}/out/featurecounts/sample.biotype_counts.tsv"

    if [[ ! -s "${counts_file}" ]]; then
        printf 'FAIL: missing or empty counts file: %s\n' "${counts_file}" >&2
        return 1
    fi
    if [[ ! -s "${summary_file}" ]]; then
        printf 'FAIL: missing or empty summary file: %s\n' "${summary_file}" >&2
        return 1
    fi

    while IFS=$'\t' read -r geneid chrom start end strand length count; do
        if [[ "${geneid}" == "GENE_A" ]]; then
            gene_row="${geneid}|${chrom}|${start}|${end}|${strand}|${length}|${count}"
        fi
    done < "${counts_file}"

    if [[ "${gene_row}" != "GENE_A|chr1|1|100|+|100|2" ]]; then
        printf 'FAIL: unexpected GENE_A counts row: expected=<GENE_A|chr1|1|100|+|100|2> actual=<%s>\n' \
            "${gene_row}" >&2
        return 1
    fi

    while IFS=$'\t' read -r status value; do
        case "${status}" in
            Assigned) assigned="${value}" ;;
            Unassigned_NoFeatures) no_features="${value}" ;;
        esac
    done < "${summary_file}"

    if [[ "${assigned}" != "2" || "${no_features}" != "1" ]]; then
        printf 'FAIL: unexpected assignment summary: Assigned=<%s> Unassigned_NoFeatures=<%s>\n' \
            "${assigned}" "${no_features}" >&2
        return 1
    fi

    if [[ ! -s "${biotype_file}" ]]; then
        printf 'FAIL: missing or empty biotype counts file: %s\n' "${biotype_file}" >&2
        return 1
    fi

    while IFS=$'\t' read -r biotype_name biotype_value; do
        if [[ "${biotype_name}" == "protein_coding" ]]; then
            protein_coding_count="${biotype_value}"
        fi
    done < "${biotype_file}"

    if [[ "${protein_coding_count}" != "2" ]]; then
        printf 'FAIL: unexpected protein_coding biotype count: expected=<2> actual=<%s>\n' \
            "${protein_coding_count}" >&2
        return 1
    fi

    printf 'PASS: featureCounts gene count GENE_A=2, Assigned=2, Unassigned_NoFeatures=1\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_featurecounts_counting; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
