#!/bin/bash
# KunpengTest: version-evidence=upstream
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

INSTALL_DIR="/opt/3d-dna"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local readme="${INSTALL_DIR}/README.md"
    local declared=""
    local line=""

    if [[ ! -r "${readme}" ]]; then
        printf 'FAIL: packaged upstream README not readable: %s\n' "${readme}" >&2
        return 1
    fi

    while IFS= read -r line; do
        if [[ "${line}" =~ ^This\ version\ of\ the\ pipeline\ \(([0-9]+)\) ]]; then
            declared="${BASH_REMATCH[1]}"
            break
        fi
    done < "${readme}"

    if [[ -z "${declared}" ]]; then
        printf 'FAIL: no release declaration found in %s\n' "${readme}" >&2
        return 1
    fi

    if [[ "${declared}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> declared=<%s>\n' \
            "${EXPECTED_VERSION}" "${declared}" >&2
        return 1
    fi

    printf 'PASS: exact upstream release declaration: %s\n' "${declared}"
}

test_pipeline_help() {
    local output rc

    if output="$(run-asm-pipeline.sh --help 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: pipeline help exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != *"USAGE: ./run-asm-pipeline.sh"* ]]; then
        printf 'FAIL: pipeline help missing usage synopsis: %s\n' "${output}" >&2
        return 1
    fi

    if [[ "${output}" != *"--mode haploid/diploid"* ]]; then
        printf 'FAIL: pipeline help missing mode option description\n' >&2
        return 1
    fi

    printf 'PASS: pipeline help reports usage and options\n'
}

test_cprops_generation() {
    local dir="${WORK_DIR}/cprops"
    local output rc expected

    mkdir -p "${dir}"
    printf '>ctgS\nGGGGGG\n>ctgL\nAAAAAAAAAAAAAAAAAAAA\n>ctgM\nCCCCCCCCCCCCCCC\n' \
        > "${dir}/draft.fasta"

    if output="$(gawk -f "${INSTALL_DIR}/utils/generate-sorted-cprops-file.awk" \
        "${dir}/draft.fasta" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: cprops generation exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    expected=$'ctgL 1 20\nctgM 2 15\nctgS 3 6'
    if [[ "${output}" != "${expected}" ]]; then
        printf 'FAIL: cprops mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${output}" >&2
        return 1
    fi

    printf 'PASS: cprops generation assigns ids and lengths in descending size order\n'
}

test_finalize_draft() {
    local dir="${WORK_DIR}/finalize"
    local output rc actual expected
    local seq_l seq_b seq_m seq_e seq_s

    mkdir -p "${dir}"

    printf -v seq_l '%*s' 12000 ''
    seq_l="${seq_l// /A}"
    printf -v seq_b '%*s' 10000 ''
    seq_b="${seq_b// /T}"
    printf -v seq_m '%*s' 1500 ''
    seq_m="${seq_m// /C}"
    printf -v seq_e '%*s' 1000 ''
    seq_e="${seq_e// /G}"
    printf -v seq_s '%*s' 300 ''
    seq_s="${seq_s// /N}"

    printf '>ctgL\n%s\n>ctgB\n%s\n>ctgM\n%s\n>ctgE\n%s\n>ctgS\n%s\n' \
        "${seq_l}" "${seq_b}" "${seq_m}" "${seq_e}" "${seq_s}" \
        > "${dir}/sample.fasta"
    printf 'ctgL 1 12000\nctgB 2 10000\nctgM 3 1500\nctgE 4 1000\nctgS 5 300\n' \
        > "${dir}/sample.cprops"

    if output="$(cd "${dir}" && "${INSTALL_DIR}/finalize/finalize-output.sh" \
        -s 10000 sample.cprops sample.asm sample.fasta draft 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: finalize draft exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != *"Analyzing the draft assembly"* ]]; then
        printf 'FAIL: finalize draft did not report draft analysis: %s\n' \
            "${output}" >&2
        return 1
    fi

    if [[ ! -f "${dir}/input.fasta" || ! -f "${dir}/tiny.fasta" || \
          ! -f "${dir}/draft.fasta" ]]; then
        printf 'FAIL: finalize draft did not create input/tiny/draft fasta outputs\n' >&2
        return 1
    fi

    actual="$(<"${dir}/input.fasta")"
    expected=">ctgL"$'\n'"${seq_l}"$'\n'">ctgB"$'\n'"${seq_b}"
    if [[ "${actual}" != "${expected}" ]]; then
        printf 'FAIL: input.fasta mismatch: expected ctgL and ctgB (>=10000), actual=<%s>\n' \
            "${actual}" >&2
        return 1
    fi

    actual="$(<"${dir}/tiny.fasta")"
    expected=">ctgM"$'\n'"${seq_m}"$'\n'">ctgE"$'\n'"${seq_e}"
    if [[ "${actual}" != "${expected}" ]]; then
        printf 'FAIL: tiny.fasta mismatch: expected ctgM and ctgE (1000..9999), actual=<%s>\n' \
            "${actual}" >&2
        return 1
    fi

    actual="$(<"${dir}/draft.fasta")"
    expected=">ctgL"$'\n'"${seq_l}"$'\n'">ctgB"$'\n'"${seq_b}"$'\n'">ctgM"$'\n'"${seq_m}"$'\n'">ctgE"$'\n'"${seq_e}"
    if [[ "${actual}" != "${expected}" ]]; then
        printf 'FAIL: draft.fasta mismatch: expected ctgL, ctgB, ctgM and ctgE, actual=<%s>\n' \
            "${actual}" >&2
        return 1
    fi

    printf 'PASS: finalize draft partitions contigs by size threshold into expected fasta outputs\n'
}

test_construct_fasta() {
    local dir="${WORK_DIR}/construct"
    local output rc expected

    mkdir -p "${dir}"
    printf '>ctgA\nAAAACCCC\n>ctgB\nAAACCCGGG\n' > "${dir}/draft.fasta"
    printf 'ctgA 1 8\nctgB 2 9\n' > "${dir}/draft.cprops"
    printf '1 -2\n' > "${dir}/draft.asm"

    if output="$(cd "${dir}" && \
        "${INSTALL_DIR}/finalize/construct-fasta-from-asm.sh" \
        draft.cprops draft.asm draft.fasta 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: construct fasta exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    expected=$'>HiC_scaffold_1\nAAAACCCC\nCCCGGGTTT'
    if [[ "${output}" != "${expected}" ]]; then
        printf 'FAIL: constructed fasta mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${output}" >&2
        return 1
    fi

    printf 'PASS: construct fasta builds scaffold with reverse-complemented contig\n'
}

test_juicebox_cli() {
    local output rc

    if output="$(java -jar "${INSTALL_DIR}/visualize/juicebox_tools.jar" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: juicebox tools exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != *"Juicebox and Juicer Command Line Tools Usage:"* ]]; then
        printf 'FAIL: juicebox tools missing command usage: %s\n' "${output}" >&2
        return 1
    fi

    if [[ "${output}" != *"Type juicebox <commandName>"* ]]; then
        printf 'FAIL: juicebox tools missing command listing hint\n' >&2
        return 1
    fi

    printf 'PASS: juicebox command line tools run under bundled Java runtime\n'
}

main() {
    local failures=0

    if ! WORK_DIR="$(mktemp -d)"; then
        printf 'FAIL: unable to create temporary work directory\n' >&2
        return 1
    fi

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_pipeline_help; then
        failures=$((failures + 1))
    fi
    if ! test_cprops_generation; then
        failures=$((failures + 1))
    fi
    if ! test_finalize_draft; then
        failures=$((failures + 1))
    fi
    if ! test_construct_fasta; then
        failures=$((failures + 1))
    fi
    if ! test_juicebox_cli; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
