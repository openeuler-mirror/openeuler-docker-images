#!/bin/bash
# KunpengTest: version-evidence=upstream
#   lumpy-sv v0.3.1 is built from source in the Dockerfile (git clone -b v0.3.1
#   && make && cp bin/* /usr/local/bin) and therefore has no distribution
#   package metadata to query. The lumpy binary has no --version/-v flag, and
#   the VERSION string compiled from src/utils/version/version_git.h is never
#   printed by the binary (ShowHelp() prints a hard-coded banner). The release
#   version is verified by the pipeline against the upstream tag/commit that
#   the Dockerfile checks out; no in-image version assertion is emitted.

# EXPECTED_VERSION is required even though (per the evidence level above) the
# in-image tests only perform real functional assertions against it.
: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

LUMPY_BIN="lumpy"

WORKDIR=""

cleanup() {
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

# Core functional test: exercise the real structural-variant discovery data
# path. LUMPY calls variants from BEDPE evidence (text-based, no BAM/samtools
# dependency), requires a genome file to define chromosome order, and emits a
# VCF v4.2 record per called variant. A single deletion BEDPE with weight 1
# under -mw 1 must be parsed, clustered, trimmed, and emitted as an SVTYPE=DEL
# (alt <DEL>) VCF record.
test_bedpe_deletion_call() {
    local out rc

    if ! command -v "${LUMPY_BIN}" >/dev/null 2>&1; then
        echo "FAIL: ${LUMPY_BIN} not found in PATH"
        return 1
    fi

    WORKDIR="$(mktemp -d)"
    if [ -z "${WORKDIR}" ] || [ ! -d "${WORKDIR}" ]; then
        echo "FAIL: could not create temporary work directory"
        return 1
    fi

    # Genome file: chromosome name and length, two whitespace-separated fields.
    printf 'chr1\t1000000\n' > "${WORKDIR}/genome.txt"

    # BEDPE record: chrom1 start1 end1 chrom2 start2 end2 name score strand1
    # strand2 plus an extra TYPE field selecting the SV class.
    printf 'chr1\t100\t200\tchr1\t500\t600\tsample\t0\t+\t-\tTYPE:DELETION\n' \
        > "${WORKDIR}/deletion.bedpe"

    out="$( cd "${WORKDIR}" && \
        "${LUMPY_BIN}" \
            -g genome.txt \
            -t tmp \
            -mw 1 \
            -bedpe "bedpe_file:deletion.bedpe,id:sample,weight:1" \
            2>lumpy.err )"
    rc=$?

    if [ "${rc}" -ne 0 ]; then
        echo "FAIL: ${LUMPY_BIN} exited ${rc}"
        sed -n '1,20p' "${WORKDIR}/lumpy.err" >&2 2>/dev/null || true
        return 1
    fi

    if ! printf '%s\n' "${out}" | grep -q '##fileformat=VCFv4.2'; then
        echo "FAIL: no VCF v4.2 header emitted"
        return 1
    fi

    if ! printf '%s\n' "${out}" | grep -q 'SVTYPE=DEL'; then
        echo "FAIL: no DELETION variant called"
        return 1
    fi

    echo "PASS: lumpy called a DELETION from BEDPE evidence (VCF v4.2 output)"
}

main() {
    local failures=0

    if ! test_bedpe_deletion_call; then
        failures=$((failures + 1))
    fi

    if [ "${failures}" -eq 0 ]; then
        echo "ALL_TESTS_PASSED"
        return 0
    fi

    echo "TESTS_FAILED: ${failures} failure(s)"
    return 1
}

main "$@"