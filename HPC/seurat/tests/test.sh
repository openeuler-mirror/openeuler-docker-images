#!/bin/bash
# KunpengTest: version-evidence=upstream
#
# NOTE: this image's Dockerfile does NOT install R or the Seurat package, despite
# what the directory name / image-info.yml describe. It builds icebert/pblat-cluster
# (git ref "1.1") from source and installs the resulting executable as
# /usr/bin/pblat. No in-image semantic version equals EXPECTED_VERSION (the Seurat
# release encoded in the image tag), so the version is reconciled by the pipeline
# against upstream pblat-cluster evidence. This test only asserts the real
# functionality of the pblat-cluster binary the Dockerfile actually ships.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

PBLAT_BIN="pblat"

WORKDIR=""

cleanup() {
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

# Deterministic 200 bp synthetic target; the query is a 100 bp substring so the
# alignment outcome (a perfect 100 bp hit) is known exactly.
DBSEQ="TAGGCGTCGATGCCGATCCCACGGATGATAACCGATACTCGACATCCGTCACGACCGGCTGAAATATCAGCATAATGTCGACATCGCCCCGCAACATCAGTATTCCCAGGCTCCCTTGAATCCCCGGCAGTAGAACGAGTGTGTGGTTAGTACGCAAAACTTCGGCGGTAGGATCCACGCGTCACAAGTGACATCCGGCG"
QSEQ="${DBSEQ:40:100}"

test_binary() {
    if ! command -v "${PBLAT_BIN}" >/dev/null 2>&1; then
        echo "FAIL: ${PBLAT_BIN} not found in PATH"
        return 1
    fi
    if [ ! -x "$(command -v "${PBLAT_BIN}")" ]; then
        echo "FAIL: ${PBLAT_BIN} is not executable"
        return 1
    fi
    echo "PASS: ${PBLAT_BIN} present and executable"
}

test_usage() {
    local out rc

    # With no positional arguments the program calls usage() and exits 0 after
    # MPI initialization (blatSrc/blat.c: `if (argc != 4) usage();`).
    out="$("${PBLAT_BIN}" 2>&1)"
    rc=$?
    if [ "${rc}" -ne 0 ]; then
        echo "FAIL: ${PBLAT_BIN} (no args) exited ${rc}"
        return 1
    fi
    if printf '%s' "${out}" | grep -q 'pblat-cluster'; then
        echo "PASS: ${PBLAT_BIN} prints pblat-cluster usage banner"
        return 0
    fi
    echo "FAIL: ${PBLAT_BIN} output does not identify pblat-cluster"
    return 1
}

test_alignment() {
    local rc outfile

    WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/pblat-test.XXXXXX")" || {
        echo "FATAL: could not create temporary directory" >&2
        return 1
    }

    printf '>chr1\n%s\n' "${DBSEQ}" > "${WORKDIR}/db.fa" || {
        echo "FATAL: could not write database fasta" >&2
        return 1
    }
    printf '>q1\n%s\n' "${QSEQ}" > "${WORKDIR}/query.fa" || {
        echo "FATAL: could not write query fasta" >&2
        return 1
    }

    # pblat-cluster is an MPI program; a direct invocation runs as an MPI
    # singleton (1 rank), exercising the same standalone BLAT search path.
    ( cd "${WORKDIR}" && "${PBLAT_BIN}" db.fa query.fa out.psl >run.stdout 2>run.stderr )
    rc=$?
    if [ "${rc}" -ne 0 ]; then
        echo "FAIL: ${PBLAT_BIN} alignment run exited ${rc}"
        return 1
    fi

    outfile="${WORKDIR}/out.psl"
    if [ ! -s "${outfile}" ]; then
        echo "FAIL: ${PBLAT_BIN} produced no PSL output"
        return 1
    fi
    if ! grep -q 'chr1' "${outfile}" || ! grep -q 'q1' "${outfile}"; then
        echo "FAIL: PSL output lacks expected chr1/q1 alignment"
        return 1
    fi

    echo "PASS: ${PBLAT_BIN} aligned query to target and emitted a PSL hit"
}

main() {
    local failures=0

    test_binary     || failures=$((failures + 1))
    test_usage      || failures=$((failures + 1))
    test_alignment  || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        echo "ALL_TESTS_PASSED"
        return 0
    fi
    echo "TESTS_FAILED: ${failures} failure(s)"
    return 1
}

main "$@"