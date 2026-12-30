#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

SEQKIT_BIN="seqkit"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

ensure_work_dir() {
    if [[ -z "${WORK_DIR}" ]]; then
        WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/seqkit-test.XXXXXX")"
    fi
}

create_sample_fasta() {
    local fasta="$1"

    cat > "${fasta}" <<'EOF'
>seq1
ATGC
>seq2
AACCGG
EOF
}

test_version() {
    local output rc expected

    if ! command -v "${SEQKIT_BIN}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found in PATH: %s\n' "${SEQKIT_BIN}" >&2
        return 1
    fi

    if output="$("${SEQKIT_BIN}" version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: seqkit version exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "seqkit v${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<seqkit v%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${output}"
}

test_stats() {
    local fasta output rc expected

    ensure_work_dir
    fasta="${WORK_DIR}/sample.fa"
    create_sample_fasta "${fasta}"

    if output="$("${SEQKIT_BIN}" stats -T -b "${fasta}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: seqkit stats exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    expected="$(printf 'file\tformat\ttype\tnum_seqs\tsum_len\tmin_len\tavg_len\tmax_len\nsample.fa\tFASTA\tDNA\t2\t10\t4\t5.0\t6')"
    if [[ "${output}" != "${expected}" ]]; then
        printf 'FAIL: stats output mismatch:\n  expected=<%s>\n  actual=<%s>\n' \
            "${expected}" "${output}" >&2
        return 1
    fi

    printf 'PASS: stats reports exact FASTA metrics (2 seqs, sum_len 10, min 4, avg 5.0, max 6)\n'
}

test_reverse_complement() {
    local fasta output rc expected

    ensure_work_dir
    fasta="${WORK_DIR}/sample.fa"
    create_sample_fasta "${fasta}"

    if output="$("${SEQKIT_BIN}" seq -r -p -t dna -w 0 "${fasta}" 2>/dev/null)"; then
        :
    else
        rc=$?
        printf 'FAIL: seqkit seq -r -p exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    expected="$(printf '>seq1\nGCAT\n>seq2\nCCGGTT')"
    if [[ "${output}" != "${expected}" ]]; then
        printf 'FAIL: reverse complement mismatch:\n  expected=<%s>\n  actual=<%s>\n' \
            "${expected}" "${output}" >&2
        return 1
    fi

    printf 'PASS: reverse complement produced GCAT and CCGGTT\n'
}

test_fx2tab() {
    local fasta output rc expected

    ensure_work_dir
    fasta="${WORK_DIR}/sample.fa"
    create_sample_fasta "${fasta}"

    if output="$("${SEQKIT_BIN}" fx2tab -n -l -H "${fasta}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: seqkit fx2tab exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    expected="$(printf '#name\tlength\nseq1\t4\nseq2\t6')"
    if [[ "${output}" != "${expected}" ]]; then
        printf 'FAIL: fx2tab output mismatch:\n  expected=<%s>\n  actual=<%s>\n' \
            "${expected}" "${output}" >&2
        return 1
    fi

    printf 'PASS: fx2tab reports names and lengths seq1=4, seq2=6\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_stats; then
        failures=$((failures + 1))
    fi
    if ! test_reverse_complement; then
        failures=$((failures + 1))
    fi
    if ! test_fx2tab; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
