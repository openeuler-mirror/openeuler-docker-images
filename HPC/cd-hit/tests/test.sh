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

ensure_workdir() {
    if [[ -z "${WORK_DIR}" ]]; then
        if ! WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/cd-hit-test.XXXXXX")"; then
            printf 'FAIL: could not create temporary directory\n' >&2
            return 1
        fi
    fi
    return 0
}

test_binaries() {
    local bin
    for bin in cd-hit cd-hit-est cd-hit-2d cd-hit-est-2d cd-hit-div cd-hit-454 cd-hit-dup cd-hit-lap read-linker; do
        if ! command -v "${bin}" >/dev/null 2>&1; then
            printf 'FAIL: %s binary not found on PATH\n' "${bin}" >&2
            return 1
        fi
    done
    printf 'PASS: all cd-hit binaries available on PATH\n'
    return 0
}

test_version() {
    local out rc ver

    if out="$(cd-hit 2>&1)"; then
        rc=0
    else
        rc=$?
    fi

    if [[ "${rc}" -eq 0 ]]; then
        printf 'FAIL: cd-hit usage banner exited 0, expected non-zero\n' >&2
        return 1
    fi

    ver="$(printf '%s\n' "${out}" | sed -n 's/.*CD-HIT version \([^ ]*\).*/\1/p')"
    ver="${ver%%$'\n'*}"

    if [[ -z "${ver}" ]]; then
        printf 'FAIL: could not parse CD-HIT version from usage banner\n' >&2
        return 1
    fi

    if [[ "${ver}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${ver}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${ver}"
    return 0
}

test_protein_clustering() {
    local dir input output clstr log reps clusters

    if ! ensure_workdir; then
        return 1
    fi
    dir="${WORK_DIR}/protein"
    mkdir -p "${dir}"
    input="${dir}/input.fa"
    output="${dir}/output.fa"
    clstr="${output}.clstr"
    log="${dir}/cd-hit.log"

    cat > "${input}" <<'FASTA'
>seq1
MKTAYIAKQRQISFVKSHFSRQLEERLGLIEVQAPILSRVGDGTQDNLSGAEKAVQVKV
>seq2
MKTAYIAKQRQISFVKSHFSRQLEERLGLIEVQAPILSRVGDGTQDNLSGAEKAVQVKV
>seq3
MAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
FASTA

    if ! cd-hit -i "${input}" -o "${output}" -c 0.9 -T 1 >"${log}" 2>&1; then
        printf 'FAIL: cd-hit clustering exited non-zero\n' >&2
        tail -n 10 "${log}" >&2
        return 1
    fi

    if [[ ! -s "${output}" || ! -s "${clstr}" ]]; then
        printf 'FAIL: cd-hit produced no output or cluster file\n' >&2
        return 1
    fi

    if ! reps="$(grep -c '^>' "${output}")"; then
        printf 'FAIL: cd-hit output contains no representative sequences\n' >&2
        return 1
    fi
    if [[ "${reps}" -ne 2 ]]; then
        printf 'FAIL: expected 2 representative sequences, got %s\n' "${reps}" >&2
        return 1
    fi

    if ! clusters="$(grep -c '^>Cluster ' "${clstr}")"; then
        printf 'FAIL: cd-hit cluster file contains no clusters\n' >&2
        return 1
    fi
    if [[ "${clusters}" -ne 2 ]]; then
        printf 'FAIL: expected 2 clusters, got %s\n' "${clusters}" >&2
        return 1
    fi

    if ! grep -q '^>seq1$' "${output}"; then
        printf 'FAIL: expected seq1 to be a representative sequence\n' >&2
        return 1
    fi
    if ! grep -q '^>seq3$' "${output}"; then
        printf 'FAIL: expected seq3 to be a representative sequence\n' >&2
        return 1
    fi
    if grep -q '^>seq2$' "${output}"; then
        printf 'FAIL: duplicate seq2 should be clustered, not a representative\n' >&2
        return 1
    fi

    printf 'PASS: cd-hit clustered 3 protein sequences into 2 clusters\n'
    return 0
}

test_nucleotide_clustering() {
    local dir input output clstr log reps clusters

    if ! ensure_workdir; then
        return 1
    fi
    dir="${WORK_DIR}/est"
    mkdir -p "${dir}"
    input="${dir}/input.fa"
    output="${dir}/output.fa"
    clstr="${output}.clstr"
    log="${dir}/cd-hit-est.log"

    cat > "${input}" <<'FASTA'
>seqA
ACGTACGTACGTACGTACGTACGTACGTACGTACGTACGTACGTACGTACGTACGTACGT
>seqB
ACGTACGTACGTACGTACGTACGTACGTACGTACGTACGTACGTACGTACGTACGTACGT
>seqC
TTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTT
FASTA

    if ! cd-hit-est -i "${input}" -o "${output}" -c 0.9 -T 1 >"${log}" 2>&1; then
        printf 'FAIL: cd-hit-est clustering exited non-zero\n' >&2
        tail -n 10 "${log}" >&2
        return 1
    fi

    if [[ ! -s "${output}" || ! -s "${clstr}" ]]; then
        printf 'FAIL: cd-hit-est produced no output or cluster file\n' >&2
        return 1
    fi

    if ! reps="$(grep -c '^>' "${output}")"; then
        printf 'FAIL: cd-hit-est output contains no representative sequences\n' >&2
        return 1
    fi
    if [[ "${reps}" -ne 2 ]]; then
        printf 'FAIL: expected 2 representative sequences, got %s\n' "${reps}" >&2
        return 1
    fi

    if ! clusters="$(grep -c '^>Cluster ' "${clstr}")"; then
        printf 'FAIL: cd-hit-est cluster file contains no clusters\n' >&2
        return 1
    fi
    if [[ "${clusters}" -ne 2 ]]; then
        printf 'FAIL: expected 2 clusters, got %s\n' "${clusters}" >&2
        return 1
    fi

    if ! grep -q '^>seqA$' "${output}"; then
        printf 'FAIL: expected seqA to be a representative sequence\n' >&2
        return 1
    fi
    if ! grep -q '^>seqC$' "${output}"; then
        printf 'FAIL: expected seqC to be a representative sequence\n' >&2
        return 1
    fi
    if grep -q '^>seqB$' "${output}"; then
        printf 'FAIL: duplicate seqB should be clustered, not a representative\n' >&2
        return 1
    fi

    printf 'PASS: cd-hit-est clustered 3 nucleotide sequences into 2 clusters\n'
    return 0
}

main() {
    local failures=0

    if ! test_binaries; then
        failures=$((failures + 1))
    fi
    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_protein_clustering; then
        failures=$((failures + 1))
    fi
    if ! test_nucleotide_clustering; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
    return 0
}

main "$@"
