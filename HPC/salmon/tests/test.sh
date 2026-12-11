#!/bin/bash

# Functional test for the salmon 2.x single-binary release image.
#
# The Dockerfile downloads the upstream prebuilt release artifact, installs the
# `salmon` binary under /opt/salmon/bin and puts it on PATH. This test therefore
# drives the real CLI: `salmon --version` must report the injected exact version,
# and a real index -> quant run over a small in-repo transcriptome/read set must
# produce the documented quant.sf abundance table.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"
BINARY="salmon"

WORKDIR=""
cleanup() {
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

show_stderr() {
    local file="$1" line n=0
    if [ -s "${file}" ]; then
        while IFS= read -r line && [ "${n}" -lt 20 ]; do
            printf '  %s\n' "${line}" >&2
            n=$((n + 1))
        done < "${file}"
    fi
}

test_version() {
    local output rc

    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found on PATH: %s\n' "${BINARY}" >&2
        return 1
    fi

    if output="$("${BINARY}" --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: version command exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    # salmon uses clap's derived version output: "<name> <crate version>".
    if [[ "${output}" != "salmon ${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<salmon %s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${output}"
}

test_index_and_quantify() {
    local rc name length eff tpm numreads rows=0 header_ok=0
    local -A seen

    WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/salmon-test.XXXXXX")" || {
        printf 'FAIL: could not create temporary directory\n' >&2
        return 1
    }

    cat > "${WORKDIR}/transcripts.fa" <<'FASTA'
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

    cat > "${WORKDIR}/reads.fastq" <<'FASTQ'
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
            -t "${WORKDIR}/transcripts.fa" \
            -i "${WORKDIR}/index" \
            -p 2 >"${WORKDIR}/index.stdout" 2>"${WORKDIR}/index.stderr"; then
        :
    else
        rc=$?
        printf 'FAIL: salmon index exited %s\n' "${rc}" >&2
        show_stderr "${WORKDIR}/index.stderr"
        return 1
    fi

    if "${BINARY}" quant \
            -i "${WORKDIR}/index" \
            -l A \
            -r "${WORKDIR}/reads.fastq" \
            -p 2 \
            -o "${WORKDIR}/quant" >"${WORKDIR}/quant.stdout" 2>"${WORKDIR}/quant.stderr"; then
        :
    else
        rc=$?
        printf 'FAIL: salmon quant exited %s\n' "${rc}" >&2
        show_stderr "${WORKDIR}/quant.stderr"
        return 1
    fi

    if [ ! -s "${WORKDIR}/quant/quant.sf" ]; then
        printf 'FAIL: salmon quant produced no quant.sf\n' >&2
        return 1
    fi

    while IFS=$'\t' read -r name length eff tpm numreads; do
        if [ "${name}" = "Name" ]; then
            if [ "${length}" = "Length" ] && \
               [ "${eff}" = "EffectiveLength" ] && \
               [ "${tpm}" = "TPM" ] && \
               [ "${numreads}" = "NumReads" ]; then
                header_ok=1
            fi
            continue
        fi
        [ -n "${name}" ] || continue
        case "${name}" in
            tx1|tx2|tx3) ;;
            *)
                printf 'FAIL: unexpected transcript row in quant.sf: %s\n' "${name}" >&2
                return 1
                ;;
        esac
        if [ "${numreads}" != "3.000" ]; then
            printf 'FAIL: %s NumReads expected <3.000> actual <%s>\n' \
                "${name}" "${numreads}" >&2
            return 1
        fi
        if [ "${tpm}" = "0.000000" ]; then
            printf 'FAIL: %s has zero TPM\n' "${name}" >&2
            return 1
        fi
        seen["${name}"]=$(( ${seen["${name}"]:-0} + 1 ))
        rows=$((rows + 1))
    done < "${WORKDIR}/quant/quant.sf"

    if [ "${header_ok}" -ne 1 ]; then
        printf 'FAIL: quant.sf header is not Name/Length/EffectiveLength/TPM/NumReads\n' >&2
        return 1
    fi

    if [ "${rows}" -ne 3 ]; then
        printf 'FAIL: quant.sf has %s transcript rows, expected 3\n' "${rows}" >&2
        return 1
    fi

    for name in tx1 tx2 tx3; do
        if [ "${seen["${name}"]:-0}" -ne 1 ]; then
            printf 'FAIL: quant.sf is missing exactly one row for %s\n' "${name}" >&2
            return 1
        fi
    done

    printf 'PASS: index + quant mapped 9/9 reads and wrote quant.sf for 3 transcripts\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_index_and_quantify; then
        failures=$((failures + 1))
    fi

    if [ "${failures}" -gt 0 ]; then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
