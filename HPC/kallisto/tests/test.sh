#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

# kallisto is a batch/CLI transcript quantification tool installed at
# /usr/local/bin/kallisto by the image Dockerfile.  The test drives the real
# CLI: `kallisto version` reports the compiled-in KALLISTO_VERSION, and a real
# index -> quant run over a tiny transcriptome/read set must pseudoalign all
# reads and emit abundance.tsv plus run_info.json.
BINARY="kallisto"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

show_stderr() {
    local file="$1" line n=0
    if [[ -s "${file}" ]]; then
        while IFS= read -r line && (( n < 20 )); do
            printf '  %s\n' "${line}" >&2
            n=$((n + 1))
        done < "${file}"
    fi
}

is_positive_number() {
    local value="$1"
    [[ "${value}" =~ ^[0-9]+(\.[0-9]+)?$ ]] || return 1
    [[ "${value}" =~ [1-9] ]] || return 1
    return 0
}

to_micro() {
    local value="$1" int frac
    int="${value%%.*}"
    if [[ "${value}" == *.* ]]; then
        frac="${value#*.}"
    else
        frac=""
    fi
    frac="${frac}000000"
    frac="${frac:0:6}"
    printf '%s' "$((10#${int} * 1000000 + 10#${frac}))"
}

json_value() {
    local file="$1" key="$2" line
    while IFS= read -r line; do
        line="${line#"${line%%[![:space:]]*}"}"
        case "${line}" in
            "\"${key}\": "*)
                line="${line#\"${key}\": }"
                line="${line%,}"
                line="${line%\"}"
                line="${line#\"}"
                printf '%s' "${line}"
                return 0
                ;;
        esac
    done < "${file}"
    return 1
}

test_version() {
    local output rc

    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found on PATH: %s\n' "${BINARY}" >&2
        return 1
    fi

    if output="$("${BINARY}" version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: version command exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    # PrintVersion() emits "kallisto, version <KALLISTO_VERSION>" and the
    # release build uses C++17, so no trailing legacy marker is appended.
    if [[ "${output}" != "kallisto, version ${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<kallisto, version %s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${output}"
}

test_index_and_quantify() {
    local rc output name length eff counts tpm rows=0 header_ok=0
    local total_micro=0 value
    local -A seen

    WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/kallisto-test.XXXXXX")" || {
        printf 'FAIL: could not create temporary directory\n' >&2
        return 1
    }

    cat > "${WORK_DIR}/transcripts.fa" <<'FASTA'
>tx1
AAGCCCAATAAACCACTCTGACTGGCCGAATAGGGATATAGGCAACGACATGTGCGGCGACCCTTGCGAC
AGTGACGCTTTCGCCGTTGCCTAAACCTATTTGAAGGAGTCTAGCAGCCGCAGTAAGGCACAATACCTCG
TCCGTGTTACCAGACCAAACAAGACGTCCTCTTCAATGTTTAAATGACCCTCTCGTCATAAAACCTTTCT
ACTATGTGTTCCGCAAGAATCAACAACTACAATGGCGCGTCGTGAATAACGCGACGGCTGAGACGAACGG
CGCGTGAATGAAGCGCTTAAACAGCTCAGGAGCCAGTCCCCTACGTCGCATATCCTGGCCACTGGAGGTG
AAGCGAATGGTATCGATACGTAGGAGGTGTGCCTTCGTAGGCTGTTTCTC
>tx2
AGGACGCCCAACTATTCTTTCCAATCCTACATCTGTTTCTTGCGTCGTAGCGGGACCCTCCATTGTTACT
TATTAGGTTCTCGTTATGTCTCATAATCTCAGTGCTGGTGTGATAAGCAAACCACCCTACTGGCACGAAG
TTCACAGAAGTGAGATTATGTCTCGTTTGGCAGTCTTGATGCTCGGGGGACACTTCTTTAAGCTCGGTGT
GGTGGGCACGACCCTGGACGCGCGACGAAGCTAAGTTTGCAGTAATTAACCGACATCTTTGTGAACCGAC
CCACATTTGACGGTACGCTACCGCAACGGTATGTGTTAATGGAACAGACTTGCTTATGTGGACGTTGTAT
AGGGATATTACGTTACGCGTTAACCGATACATACTGGTTTCTCTCCAGTG
>tx3
GAGGTCTTGGTTGCCTCTAGTTTCTACGATATACTCATGGTAGTGTAACGCATAATCGAAGAGGGTCCTC
CCATCTCCTGTGATGCATGGTGTGCTTACTGGGATGAATGCGCCGCAAGTAGCAGGTCCCGGCGTGGATA
CCTGATAGATGGTGACTAGCATGTACAAGTAACCTTGTCTATTGAGCTTCGAGGATGCATACAAGCCCAC
CCGCAGCCGCAACAGCGACGACTAATTGATCAGTAATTTATTAAGCACGGTGTTAACTTCTGTTTAGTGG
GCTAAAATAGCAGATGTAGGGACCTCAGGAGCTAGACGGGGACCTACAACTTTGCGGGAACCAAGTTTTT
GCAGTAGTGACTAACGCCGGGAATTCCTCGATATATAGTTTGATAGCTGA
FASTA

    cat > "${WORK_DIR}/reads.fastq" <<'FASTQ'
@r_tx1_0
AAGCCCAATAAACCACTCTGACTGGCCGAATAGGGATATAGGCAACGACATGTGCGGCGACCCTTGCGACAGTGACGCTTTCGCCGTTGCCTAAACCTAT
+
IIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIII
@r_tx1_100
TTGAAGGAGTCTAGCAGCCGCAGTAAGGCACAATACCTCGTCCGTGTTACCAGACCAAACAAGACGTCCTCTTCAATGTTTAAATGACCCTCTCGTCATA
+
IIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIII
@r_tx1_200
AAACCTTTCTACTATGTGTTCCGCAAGAATCAACAACTACAATGGCGCGTCGTGAATAACGCGACGGCTGAGACGAACGGCGCGTGAATGAAGCGCTTAA
+
IIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIII
@r_tx2_0
AGGACGCCCAACTATTCTTTCCAATCCTACATCTGTTTCTTGCGTCGTAGCGGGACCCTCCATTGTTACTTATTAGGTTCTCGTTATGTCTCATAATCTC
+
IIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIII
@r_tx2_100
AGTGCTGGTGTGATAAGCAAACCACCCTACTGGCACGAAGTTCACAGAAGTGAGATTATGTCTCGTTTGGCAGTCTTGATGCTCGGGGGACACTTCTTTA
+
IIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIII
@r_tx2_200
AGCTCGGTGTGGTGGGCACGACCCTGGACGCGCGACGAAGCTAAGTTTGCAGTAATTAACCGACATCTTTGTGAACCGACCCACATTTGACGGTACGCTA
+
IIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIII
@r_tx3_0
GAGGTCTTGGTTGCCTCTAGTTTCTACGATATACTCATGGTAGTGTAACGCATAATCGAAGAGGGTCCTCCCATCTCCTGTGATGCATGGTGTGCTTACT
+
IIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIII
@r_tx3_100
GGGATGAATGCGCCGCAAGTAGCAGGTCCCGGCGTGGATACCTGATAGATGGTGACTAGCATGTACAAGTAACCTTGTCTATTGAGCTTCGAGGATGCAT
+
IIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIII
@r_tx3_200
ACAAGCCCACCCGCAGCCGCAACAGCGACGACTAATTGATCAGTAATTTATTAAGCACGGTGTTAACTTCTGTTTAGTGGGCTAAAATAGCAGATGTAGG
+
IIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIII
FASTQ

    if "${BINARY}" index \
            -i "${WORK_DIR}/index.idx" \
            -T "${WORK_DIR}/tmp" \
            "${WORK_DIR}/transcripts.fa" \
            >"${WORK_DIR}/index.stdout" 2>"${WORK_DIR}/index.stderr"; then
        :
    else
        rc=$?
        printf 'FAIL: kallisto index exited %s\n' "${rc}" >&2
        show_stderr "${WORK_DIR}/index.stderr"
        return 1
    fi

    if [[ ! -s "${WORK_DIR}/index.idx" ]]; then
        printf 'FAIL: kallisto index did not produce a non-empty index file\n' >&2
        show_stderr "${WORK_DIR}/index.stderr"
        return 1
    fi

    if "${BINARY}" quant \
            --single -l 150 -s 20 \
            -i "${WORK_DIR}/index.idx" \
            -o "${WORK_DIR}/quant" \
            "${WORK_DIR}/reads.fastq" \
            >"${WORK_DIR}/quant.stdout" 2>"${WORK_DIR}/quant.stderr"; then
        :
    else
        rc=$?
        printf 'FAIL: kallisto quant exited %s\n' "${rc}" >&2
        show_stderr "${WORK_DIR}/quant.stderr"
        return 1
    fi

    if [[ ! -s "${WORK_DIR}/quant/abundance.tsv" ]]; then
        printf 'FAIL: kallisto quant produced no abundance.tsv\n' >&2
        show_stderr "${WORK_DIR}/quant.stderr"
        return 1
    fi

    if [[ ! -s "${WORK_DIR}/quant/run_info.json" ]]; then
        printf 'FAIL: kallisto quant produced no run_info.json\n' >&2
        show_stderr "${WORK_DIR}/quant.stderr"
        return 1
    fi

    while IFS=$'\t' read -r name length eff counts tpm; do
        if [[ "${name}" == "target_id" ]]; then
            if [[ "${length}" == "length" && "${eff}" == "eff_length" && \
                  "${counts}" == "est_counts" && "${tpm}" == "tpm" ]]; then
                header_ok=1
            fi
            continue
        fi
        [[ -n "${name}" ]] || continue
        case "${name}" in
            tx1|tx2|tx3) ;;
            *)
                printf 'FAIL: unexpected transcript row in abundance.tsv: %s\n' "${name}" >&2
                return 1
                ;;
        esac
        if ! is_positive_number "${length}"; then
            printf 'FAIL: %s has invalid length <%s>\n' "${name}" "${length}" >&2
            return 1
        fi
        if ! is_positive_number "${eff}"; then
            printf 'FAIL: %s has invalid eff_length <%s>\n' "${name}" "${eff}" >&2
            return 1
        fi
        if ! is_positive_number "${counts}"; then
            printf 'FAIL: %s has zero/invalid est_counts <%s>\n' "${name}" "${counts}" >&2
            return 1
        fi
        if ! is_positive_number "${tpm}"; then
            printf 'FAIL: %s has zero/invalid tpm <%s>\n' "${name}" "${tpm}" >&2
            return 1
        fi
        value="$(to_micro "${counts}")"
        if (( value < 2900000 || value > 3100000 )); then
            printf 'FAIL: %s est_counts expected about 3, actual <%s>\n' \
                "${name}" "${counts}" >&2
            return 1
        fi
        total_micro=$((total_micro + value))
        seen["${name}"]=$(( ${seen["${name}"]:-0} + 1 ))
        rows=$((rows + 1))
    done < "${WORK_DIR}/quant/abundance.tsv"

    if (( header_ok != 1 )); then
        printf 'FAIL: abundance.tsv header is not target_id/length/eff_length/est_counts/tpm\n' >&2
        return 1
    fi
    if (( rows != 3 )); then
        printf 'FAIL: abundance.tsv has %s transcript rows, expected 3\n' "${rows}" >&2
        return 1
    fi
    for name in tx1 tx2 tx3; do
        if (( ${seen["${name}"]:-0} != 1 )); then
            printf 'FAIL: abundance.tsv is missing exactly one row for %s\n' "${name}" >&2
            return 1
        fi
    done
    if (( total_micro < 8900000 || total_micro > 9100000 )); then
        printf 'FAIL: total est_counts expected about 9, got %s.%06s\n' \
            "$((total_micro / 1000000))" "$((total_micro % 1000000))" >&2
        return 1
    fi

    if [[ "$(json_value "${WORK_DIR}/quant/run_info.json" kallisto_version)" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: run_info.json kallisto_version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" \
            "$(json_value "${WORK_DIR}/quant/run_info.json" kallisto_version)" >&2
        return 1
    fi
    for value in n_targets:3 n_processed:9 n_pseudoaligned:9 n_unique:9; do
        local key="${value%%:*}" expected="${value#*:}" actual
        actual="$(json_value "${WORK_DIR}/quant/run_info.json" "${key}")"
        if [[ "${actual}" != "${expected}" ]]; then
            printf 'FAIL: run_info.json %s expected=<%s> actual=<%s>\n' \
                "${key}" "${expected}" "${actual}" >&2
            return 1
        fi
    done

    printf 'PASS: index + quant pseudoaligned 9/9 reads and wrote abundance.tsv for 3 transcripts\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_index_and_quantify; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
