#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="prodigal"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local output rc actual

    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${BINARY}" >&2
        return 1
    fi

    if output="$("${BINARY}" -v 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: version command exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    actual="$(printf '%s\n' "${output}" | sed -n 's/^Prodigal V\([^:]*\):.*/\1/p' | head -n 1)"
    if [[ -z "${actual}" ]]; then
        printf 'FAIL: could not parse version from output: %s\n' "${output}" >&2
        return 1
    fi

    if [[ "${actual}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${actual}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${actual}"
}

test_gene_prediction() {
    local input output proteins log rc cds_count protein_count valid_count

    WORK_DIR="$(mktemp -d)"
    input="${WORK_DIR}/synthetic_genome.fna"
    output="${WORK_DIR}/genes.gff"
    proteins="${WORK_DIR}/proteins.faa"

    if ! awk 'BEGIN {
        n = split("GCT GCC GCA GCG GAA GAG CTG CTT AAA AAG CGT CGC GAT GAC TTT TTC GGT GGC CAT CAC ATT ATC CCA CCG ACT ACC TCT TCC TGG TAT TAC GTT GTC", c, " ");
        seq = "";
        for (g = 0; g < 24; g++) {
            seq = seq "ATG";
            for (i = 0; i < 299; i++) {
                seq = seq c[((g * 7 + i) % n) + 1];
            }
            seq = seq "TAA";
            for (i = 0; i < 100; i++) {
                seq = seq substr("ACGT", ((g + i) % 4) + 1, 1);
            }
        }
        print ">synthetic_genome";
        for (i = 1; i <= length(seq); i += 70) {
            print substr(seq, i, 70);
        }
    }' > "${input}"; then
        printf 'FAIL: could not generate synthetic genome input\n' >&2
        return 1
    fi

    if log="$("${BINARY}" -i "${input}" -o "${output}" -f gff -a "${proteins}" -q 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: prodigal gene prediction exited %s: %s\n' "${rc}" "${log}" >&2
        return 1
    fi

    if [[ ! -s "${output}" ]]; then
        printf 'FAIL: GFF output file missing or empty: %s\n' "${output}" >&2
        return 1
    fi

    if ! grep -q '^##gff-version' "${output}"; then
        printf 'FAIL: GFF output lacks gff-version header\n' >&2
        return 1
    fi

    cds_count="$(awk -F '\t' '$3 == "CDS" {c++} END {print c + 0}' "${output}")"
    if (( cds_count < 1 )); then
        printf 'FAIL: no CDS features predicted in GFF output\n' >&2
        return 1
    fi

    valid_count="$(awk -F '\t' '$3 == "CDS" && $1 == "synthetic_genome" && $4 >= 1 && $5 <= 24072 && $4 <= $5 && ($7 == "+" || $7 == "-") {c++} END {print c + 0}' "${output}")"
    if (( valid_count != cds_count )); then
        printf 'FAIL: GFF CDS coordinates/strand invalid: valid=%s total=%s\n' \
            "${valid_count}" "${cds_count}" >&2
        return 1
    fi

    if [[ ! -s "${proteins}" ]]; then
        printf 'FAIL: protein translation output missing or empty: %s\n' "${proteins}" >&2
        return 1
    fi

    protein_count="$(grep -c '^>' "${proteins}")"
    if (( protein_count != cds_count )); then
        printf 'FAIL: protein record count mismatch: proteins=%s CDS=%s\n' \
            "${protein_count}" "${cds_count}" >&2
        return 1
    fi

    printf 'PASS: predicted %s CDS features with matching protein translations\n' "${cds_count}"
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_gene_prediction; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
