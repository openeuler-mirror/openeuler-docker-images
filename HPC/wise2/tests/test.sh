#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="genewise"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local output rc reported_version

    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${BINARY}" >&2
        return 1
    fi

    if output="$("${BINARY}" -version 2>&1)"; then
        rc=0
    else
        rc=$?
    fi

    # Upstream show_version() exits with status 63 after printing.
    if [[ "${rc}" -ne 0 && "${rc}" -ne 63 ]]; then
        printf 'FAIL: genewise -version exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    reported_version=""
    if [[ "${output}" =~ Version:\ [$]Name:\ wise([0-9]+)-([0-9]+)-([0-9]+)\ [$] ]]; then
        reported_version="${BASH_REMATCH[1]}.${BASH_REMATCH[2]}.${BASH_REMATCH[3]}"
    fi

    if [[ -z "${reported_version}" ]]; then
        printf 'FAIL: could not parse version from genewise output: %s\n' \
            "${output}" >&2
        return 1
    fi

    if [[ "${reported_version}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${reported_version}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${reported_version}"
}

test_genewise_intron_alignment() {
    local pep dna output rc gff_summary
    local translation expected_protein

    WORK_DIR="$(mktemp -d)" || {
        printf 'FAIL: could not create temporary directory\n' >&2
        return 1
    }

    pep="${WORK_DIR}/protein.pep"
    dna="${WORK_DIR}/genomic.dna"
    expected_protein="MVNSNQNQNGNSNGHDDDFPQDSITEPEHMRKLFIGGLDYRTTDENLKAHFEKWGNIVDVV"

    cat > "${pep}" <<'EOF'
>synth_protein
MVNSNQNQNGNSNGHDDDFPQDSITEPEHMRKLFIGGLDYRTTDENLKAHFEKWGNIVDVV
EOF

    cat > "${dna}" <<'EOF'
>synth_dna
ATGGTTAATTCTAATCAAAATCAAAATGGTAATTCTAATGGTCATGATGATGATTTTCCT
CAAGATTCTATTACTGAACCTGAACATATGGTACGTACGTACGTACGTACGTACGTACGT
ACGTACGTACGTAGCGTAAACTGTTTATTGGTGGTCTGGATTATCGTACTACTGATGAAA
ATCTGAAAGCTCATTTTGAAAAATGGGGTAATATTGTTGATGTTGTT
EOF

    if output="$("${BINARY}" -quiet -gff -trans "${pep}" "${dna}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: genewise alignment exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    gff_summary="$(printf '%s\n' "${output}" | awk -F '\t' '
        $1 == "synth_dna" && $2 == "GeneWise" && $3 == "match" && $4 == 1 && $5 == 227 && $7 == "+" {match_count++}
        $1 == "synth_dna" && $2 == "GeneWise" && $3 == "cds" && $4 == 1 && $5 == 90 && $7 == "+" {cds1++}
        $1 == "synth_dna" && $2 == "GeneWise" && $3 == "intron" && $4 == 91 && $5 == 134 && $7 == "+" {intron++}
        $1 == "synth_dna" && $2 == "GeneWise" && $3 == "cds" && $4 == 135 && $5 == 227 && $7 == "+" {cds2++}
        END { printf "%d %d %d %d", match_count + 0, cds1 + 0, intron + 0, cds2 + 0 }
    ')"

    if [[ "${gff_summary}" != "1 1 1 1" ]]; then
        printf 'FAIL: GFF gene structure mismatch (match cds1 intron cds2): actual=<%s> output=<%s>\n' \
            "${gff_summary}" "${output}" >&2
        return 1
    fi

    translation="$(printf '%s\n' "${output}" | awk '
        /^>synth_dna\.\[1:227\]\.sp\.tr$/ {in_translation = 1; next}
        in_translation && /^\/\/$/ {exit}
        in_translation {gsub(/[[:space:]]/, ""); printf "%s", $0}
    ')"

    if [[ "${translation}" != "${expected_protein}" ]]; then
        printf 'FAIL: spliced translation mismatch: expected=<%s> actual=<%s>\n' \
            "${expected_protein}" "${translation}" >&2
        return 1
    fi

    printf 'PASS: genewise recovered two exons (1-90, 135-227), intron 91-134 and exact translation\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_genewise_intron_alignment; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
