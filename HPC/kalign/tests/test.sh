#!/bin/bash

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WORKDIR=""
cleanup() {
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local out

    if ! command -v kalign >/dev/null 2>&1; then
        echo "FAIL: kalign binary not found on PATH"
        return 1
    fi

    out="$(kalign --version 2>/dev/null || true)"
    if [ "${out}" = "kalign ${EXPECTED_VERSION}" ]; then
        echo "PASS: exact version: ${out}"
        return 0
    fi
    echo "FAIL: expected 'kalign ${EXPECTED_VERSION}', got '${out}'"
    return 1
}

test_alignment() {
    local input out seqcount line cur idx aln_len all_equal i
    local -a lengths

    WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/kalign-test.XXXXXX")" || {
        echo "FAIL: could not create temporary directory"
        return 1
    }
    input="${WORKDIR}/input.fa"
    out="${WORKDIR}/out.fa"

    cat > "${input}" <<'FASTA'
>seq1
MKWVTFISLLFLFSSAYS
>seq2
MKWVTFISLLFLFSSAYSRG
>seq3
MKWVTFISLLFLFSSAY
FASTA

    if ! kalign -i "${input}" -o "${out}" >"${WORKDIR}/align.stdout" 2>"${WORKDIR}/align.stderr"; then
        echo "FAIL: kalign alignment exited non-zero"
        if [ -s "${WORKDIR}/align.stderr" ]; then
            tail -n 10 "${WORKDIR}/align.stderr" >&2
        fi
        return 1
    fi

    if [ ! -s "${out}" ]; then
        echo "FAIL: kalign produced no output alignment"
        return 1
    fi

    seqcount="$(grep -c '^>' "${out}")"
    if [ "${seqcount}" -ne 3 ]; then
        echo "FAIL: expected 3 aligned sequences, got ${seqcount}"
        return 1
    fi

    idx=0
    cur=""
    while IFS= read -r line; do
        case "${line}" in
            '>'*)
                if [ -n "${cur}" ]; then
                    lengths[idx]=${#cur}
                    idx=$((idx + 1))
                    cur=""
                fi
                ;;
            *)
                cur="${cur}${line}"
                ;;
        esac
    done < "${out}"
    if [ -n "${cur}" ]; then
        lengths[idx]=${#cur}
        idx=$((idx + 1))
    fi

    if [ "${idx}" -ne 3 ]; then
        echo "FAIL: expected 3 sequences in alignment, parsed ${idx}"
        return 1
    fi

    aln_len="${lengths[0]}"
    all_equal=1
    for ((i = 1; i < 3; i++)); do
        if [ "${lengths[i]}" -ne "${aln_len}" ]; then
            all_equal=0
        fi
    done

    if [ "${aln_len}" -le 0 ] || [ "${all_equal}" -ne 1 ]; then
        echo "FAIL: aligned sequences have empty or unequal lengths (${lengths[*]})"
        return 1
    fi

    echo "PASS: aligned 3 protein sequences to equal length ${aln_len}"
    return 0
}

main() {
    local failures=0

    test_version   || failures=$((failures + 1))
    test_alignment || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        echo "ALL_TESTS_PASSED"
        return 0
    fi
    echo "TESTS_FAILED: ${failures} failure(s)"
    return 1
}

main "$@"
