#!/bin/bash

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

VELVETH_BIN="velveth"
VELVETG_BIN="velvetg"

WORKDIR=""
cleanup() {
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

test_binaries() {
    if ! command -v "${VELVETH_BIN}" >/dev/null 2>&1; then
        echo "FAIL: ${VELVETH_BIN} not found in PATH"
        return 1
    fi
    if ! command -v "${VELVETG_BIN}" >/dev/null 2>&1; then
        echo "FAIL: ${VELVETG_BIN} not found in PATH"
        return 1
    fi
    echo "PASS: velveth and velvetg are available"
}

# velveth (run with no arguments) prints its version banner on stdout and
# exits 0; the version line is emitted as `Version %i.%i.%2.2i` from the
# VERSION_NUMBER/RELEASE_NUMBER/UPDATE_NUMBER constants (src/globals.h,
# src/run.c) so it is an independent, exact semantic version source.
test_version() {
    local out version_line

    out="$(velveth 2>&1 || true)"
    version_line="$(printf '%s\n' "${out}" | grep -E '^Version [0-9]+\.[0-9]+\.[0-9]+$' | head -n 1)"

    if [ "${version_line}" = "Version ${EXPECTED_VERSION}" ]; then
        echo "PASS: exact version: ${version_line}"
        return 0
    fi
    echo "FAIL: expected 'Version ${EXPECTED_VERSION}', got '${version_line}'"
    return 1
}

test_de_bruijn_assembly() {
    local ref ref_len read_len kmin asm_dir reads_file
    local i out seqlen

    ref="GATCGTAGCTAGCTAGCATCGATCGATCGTACGTACGTACGCTAGCTAGCATGCATGCATGCTAGCATCGATCGTACGATCTAGCTAGCTAGCTAGCATGCATCGATCGTAGCTAGCTAG"
    read_len=35
    kmin=42

    WORKDIR="$(mktemp -d)"
    reads_file="${WORKDIR}/reads.fa"
    asm_dir="${WORKDIR}/asm"

    ref_len="${#ref}"
    : > "${reads_file}"
    for ((i = 0; i <= ref_len - read_len; i++)); do
        printf '>read_%03d\n%s\n' "${i}" "${ref:i:read_len}"
    done > "${reads_file}"

    if ! out="$(velveth "${asm_dir}" 21 -short -fasta "${reads_file}" 2>&1)"; then
        echo "FAIL: velveth hashing failed: $(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-200)"
        return 1
    fi

    if [ ! -s "${asm_dir}/Sequences" ] || [ ! -s "${asm_dir}/Roadmaps" ]; then
        echo "FAIL: velveth did not produce Sequences/Roadmaps"
        return 1
    fi

    if ! out="$(velvetg "${asm_dir}" 2>&1)"; then
        echo "FAIL: velvetg assembly failed: $(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-200)"
        return 1
    fi

    if [ ! -s "${asm_dir}/contigs.fa" ]; then
        echo "FAIL: velvetg did not produce contigs.fa"
        return 1
    fi

    if ! grep -q '^>' "${asm_dir}/contigs.fa"; then
        echo "FAIL: contigs.fa contains no contig header"
        return 1
    fi

    seqlen="$(grep -v '^>' "${asm_dir}/contigs.fa" | tr -d '[:space:]' | wc -c | tr -d '[:space:]')"
    if [ "${seqlen}" -lt "${kmin}" ]; then
        echo "FAIL: assembled contig too short (${seqlen} bp < ${kmin} bp)"
        return 1
    fi

    echo "PASS: de Bruijn assembly produced ${seqlen} bp of contigs from synthetic reads"
}

main() {
    local failures=0

    test_binaries || failures=$((failures + 1))
    test_version || failures=$((failures + 1))
    test_de_bruijn_assembly || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        echo "ALL_TESTS_PASSED"
        return 0
    fi
    echo "TESTS_FAILED: ${failures} failure(s)"
    return 1
}

main "$@"
