#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="sniffles"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local output rc expected_line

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

    expected_line="Sniffles2, Version ${EXPECTED_VERSION}"
    if [[ "${output}" != "${expected_line}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${expected_line}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${output}"
}

test_bam_vcf_calling() {
    local bam vcf output rc data_line
    local chrom pos id ref alt qual filter info format sample

    WORK_DIR="$(mktemp -d)"
    bam="${WORK_DIR}/sample.bam"
    vcf="${WORK_DIR}/calls.vcf"

    if ! python3 - "${bam}" <<'PY'
import sys
import pysam

bam_path = sys.argv[1]
header = {
    "HD": {"VN": "1.6", "SO": "coordinate"},
    "SQ": [{"SN": "chr1", "LN": 1000000}],
}
with pysam.AlignmentFile(bam_path, "wb", header=header) as bam:
    for i in range(10):
        read = pysam.AlignedSegment()
        read.query_name = f"read{i}"
        read.query_sequence = "A" * 4500
        read.flag = 0
        read.reference_id = 0
        read.reference_start = 1000
        read.mapping_quality = 60
        read.cigar = [(0, 1950), (2, 100), (0, 2550)]
        read.query_qualities = pysam.qualitystring_to_array("I" * 4500)
        read.set_tag("NM", 0)
        bam.write(read)
pysam.index(bam_path)
PY
    then
        printf 'FAIL: could not create indexed BAM fixture\n' >&2
        return 1
    fi

    if output="$("${BINARY}" --input "${bam}" --vcf "${vcf}" --threads 1 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: sniffles calling exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -s "${vcf}" ]]; then
        printf 'FAIL: VCF output not created: %s\n%s\n' "${vcf}" "${output}" >&2
        return 1
    fi

    if ! grep -Fxq "##source=Sniffles2_${EXPECTED_VERSION}" "${vcf}"; then
        printf 'FAIL: VCF header missing exact source line for version %s\n' "${EXPECTED_VERSION}" >&2
        grep '^##source=' "${vcf}" >&2
        return 1
    fi

    if ! grep -Fxq "##contig=<ID=chr1,length=1000000>" "${vcf}"; then
        printf 'FAIL: VCF header missing chr1 contig declaration\n' >&2
        return 1
    fi

    data_line="$(grep -m1 '^chr1' "${vcf}")"
    if [[ -z "${data_line}" ]]; then
        printf 'FAIL: no deletion SV call on chr1 in VCF\n' >&2
        return 1
    fi

    IFS=$'\t' read -r chrom pos id ref alt qual filter info format sample <<< "${data_line}"

    if [[ "${chrom}" != "chr1" || "${pos}" != "2950" || "${alt}" != "<DEL>" || "${filter}" != "PASS" ]]; then
        printf 'FAIL: unexpected DEL call: chrom=<%s> pos=<%s> alt=<%s> filter=<%s> line=<%s>\n' \
            "${chrom}" "${pos}" "${alt}" "${filter}" "${data_line}" >&2
        return 1
    fi

    if [[ "${info}" != *"SVTYPE=DEL"* || "${info}" != *"SVLEN=-100"* || \
          "${info}" != *"END=3050"* || "${info}" != *"SUPPORT=10"* ]]; then
        printf 'FAIL: DEL INFO fields mismatch: %s\n' "${info}" >&2
        return 1
    fi

    if [[ "${format}" != "GT:GQ:DR:DV:PS" || "${sample}" != "1/1:"* ]]; then
        printf 'FAIL: unexpected genotype columns: format=<%s> sample=<%s>\n' \
            "${format}" "${sample}" >&2
        return 1
    fi

    printf 'PASS: BAM to VCF calling reports DEL chr1:2950 SVLEN=-100 SUPPORT=10\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_bam_vcf_calling; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
