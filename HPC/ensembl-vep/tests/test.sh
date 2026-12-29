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
    local out rc line reported

    if ! command -v vep >/dev/null 2>&1; then
        printf 'FAIL: vep binary not found in PATH\n' >&2
        return 1
    fi

    if out="$(vep --help 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: vep --help exited %s: %s\n' "${rc}" "${out}" >&2
        return 1
    fi

    if ! line="$(printf '%s\n' "${out}" | grep -m1 -E '^[[:space:]]*ensembl-vep[[:space:]]*:')"; then
        printf 'FAIL: ensembl-vep version line not found in vep --help output\n' >&2
        return 1
    fi

    reported="$(printf '%s' "${line}" | sed -E 's/.*:[[:space:]]*//')"
    if [[ "${reported}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${reported}" >&2
        return 1
    fi

    printf 'PASS: vep --help reports ensembl-vep version %s\n' "${reported}"
}

test_filter_vep_tab() {
    local input filtered count_out rc data_lines

    if ! command -v filter_vep >/dev/null 2>&1; then
        printf 'FAIL: filter_vep binary not found in PATH\n' >&2
        return 1
    fi

    if [[ -z "${WORK_DIR}" ]]; then
        WORK_DIR="$(mktemp -d)"
    fi
    input="${WORK_DIR}/vep_output.tsv"
    filtered="${WORK_DIR}/filtered.tsv"

    cat > "${input}" <<'EOF'
## ENSEMBL VARIANT EFFECT PREDICTOR v116.3
#Uploaded_variation	Location	Allele	Gene	Feature	Feature_type	Consequence	cDNA_position	CDS_position	Protein_position	Amino_acids	Codons	Existing_variation	Extra
rs1	1:100	A	ENSG1	ENST1	Transcript	missense_variant	10	10	4	R/H	Cgc/Cac	-	-
rs2	1:200	C	ENSG2	ENST2	Transcript	synonymous_variant	20	20	7	L/L	Ctg/Ctc	-	-
rs3	1:300	G	ENSG3	ENST3	Transcript	intron_variant	-	-	-	-	-	-	-
EOF

    if count_out="$(filter_vep --format tab -i "${input}" \
        --filter "Consequence is missense_variant" --count)"; then
        :
    else
        rc=$?
        printf 'FAIL: filter_vep --count exited %s: %s\n' "${rc}" "${count_out}" >&2
        return 1
    fi

    if [[ "${count_out}" != "1" ]]; then
        printf 'FAIL: filter_vep tab count mismatch: expected=<1> actual=<%s>\n' \
            "${count_out}" >&2
        return 1
    fi

    if filter_vep --format tab -i "${input}" \
        --filter "Consequence is missense_variant" \
        -o "${filtered}" --force_overwrite; then
        :
    else
        rc=$?
        printf 'FAIL: filter_vep write-run exited %s\n' "${rc}" >&2
        return 1
    fi

    data_lines="$(grep -c -v '^#' "${filtered}")"
    if [[ "${data_lines}" != "1" ]]; then
        printf 'FAIL: filtered TSV should contain 1 data line, got <%s>\n' \
            "${data_lines}" >&2
        return 1
    fi
    if ! grep -q '^rs1' "${filtered}"; then
        printf 'FAIL: filtered TSV missing matching variant rs1\n' >&2
        return 1
    fi
    if grep -q '^rs2' "${filtered}" || grep -q '^rs3' "${filtered}"; then
        printf 'FAIL: filtered TSV contains non-matching variants\n' >&2
        return 1
    fi

    printf 'PASS: filter_vep filters VEP tab output by consequence\n'
}

test_filter_vep_vcf() {
    local input filtered count_out rc data_lines

    if [[ -z "${WORK_DIR}" ]]; then
        WORK_DIR="$(mktemp -d)"
    fi
    input="${WORK_DIR}/vep_output.vcf"
    filtered="${WORK_DIR}/filtered.vcf"

    cat > "${input}" <<'EOF'
##fileformat=VCFv4.2
##INFO=<ID=CSQ,Number=.,Type=String,Description="Consequence annotations from Ensembl VEP. Format: Allele|Consequence|IMPACT|SYMBOL|Gene">
#CHROM	POS	ID	REF	ALT	QUAL	FILTER	INFO
1	100	rs1	A	G	.	PASS	CSQ=G|missense_variant|MODERATE|GENE1|ENSG1
1	200	rs2	C	T	.	PASS	CSQ=T|synonymous_variant|LOW|GENE2|ENSG2
EOF

    if count_out="$(filter_vep --format vcf -i "${input}" \
        --filter "Consequence is missense_variant" --count)"; then
        :
    else
        rc=$?
        printf 'FAIL: filter_vep VCF --count exited %s: %s\n' "${rc}" "${count_out}" >&2
        return 1
    fi

    if [[ "${count_out}" != "1" ]]; then
        printf 'FAIL: filter_vep VCF count mismatch: expected=<1> actual=<%s>\n' \
            "${count_out}" >&2
        return 1
    fi

    if filter_vep --format vcf -i "${input}" \
        --filter "Consequence is missense_variant" --only_matched \
        -o "${filtered}" --force_overwrite; then
        :
    else
        rc=$?
        printf 'FAIL: filter_vep VCF write-run exited %s\n' "${rc}" >&2
        return 1
    fi

    data_lines="$(grep -c -v '^#' "${filtered}")"
    if [[ "${data_lines}" != "1" ]]; then
        printf 'FAIL: filtered VCF should contain 1 data line, got <%s>\n' \
            "${data_lines}" >&2
        return 1
    fi
    if ! grep -q 'rs1' "${filtered}" || ! grep -q 'missense_variant' "${filtered}"; then
        printf 'FAIL: filtered VCF missing matched missense variant rs1\n' >&2
        return 1
    fi
    if grep -q 'rs2' "${filtered}"; then
        printf 'FAIL: filtered VCF contains non-matching variant rs2\n' >&2
        return 1
    fi

    printf 'PASS: filter_vep filters VCF CSQ annotations\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_filter_vep_tab; then
        failures=$((failures + 1))
    fi
    if ! test_filter_vep_vcf; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
