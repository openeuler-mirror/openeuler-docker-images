#!/bin/bash

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WORKDIR=""

cleanup() {
    [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ] && rm -rf "${WORKDIR}"
}
trap cleanup EXIT

test_version() {
    local out
    out="$(python3 -c 'import fasta; print(fasta.__version__)' 2>&1 || true)"
    if [ "${out}" = "${EXPECTED_VERSION}" ]; then
        echo "PASS: exact fasta version ${out}"
        return 0
    fi
    echo "FAIL: expected fasta version ${EXPECTED_VERSION}, got '${out}'"
    return 1
}

test_core_function() {
    local out rc=0
    WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/fasta-test.XXXXXX")"

    out="$(python3 - "${WORKDIR}" 2>&1 <<'PY'
import os
import sys

wd = sys.argv[1]

from fasta import FASTA, FASTQ

fa_path = os.path.join(wd, "seqs.fasta")
with open(fa_path, "w") as handle:
    handle.write(">seq1 first sequence\nACGTACGT\n")
    handle.write(">seq2 second sequence\nTTTTGGGGCCCCAAAA\n")

fa = FASTA(fa_path)
assert len(fa) == 2, "len(fa) == %r" % len(fa)
assert fa.first.id == "seq1", "first id == %r" % fa.first.id
assert str(fa.first.seq) == "ACGTACGT", "first seq == %r" % str(fa.first.seq)
assert fa.ids == frozenset(["seq1", "seq2"]), "ids == %r" % sorted(fa.ids)

fq_path = os.path.join(wd, "reads.fastq")
with open(fq_path, "w") as handle:
    handle.write("@read1\nACGTACGT\n+\nIIIIIIII\n")

fq = FASTQ(fq_path)
assert len(fq) == 1, "len(fq) == %r" % len(fq)
assert fq.first.id == "read1", "fastq first id == %r" % fq.first.id

converted = fq.to_fasta(os.path.join(wd, "reads.fasta"))
assert len(converted) == 1, "len(converted) == %r" % len(converted)
assert converted.first.id == "read1", "converted first id == %r" % converted.first.id

print("FASTA_CORE_OK")
PY
)" || rc=$?

    if [ "${rc}" -ne 0 ] || ! grep -q 'FASTA_CORE_OK' <<<"${out}"; then
        printf '%s\n' "${out}" >&2
        echo "FAIL: core sequence read/write path did not complete (rc=${rc})"
        return 1
    fi

    echo "PASS: FASTA/FASTQ read parsed, counted, and FASTQ->FASTA converted"
    return 0
}

main() {
    local failures=0
    test_version || failures=$((failures + 1))
    test_core_function || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        echo "ALL_TESTS_PASSED"
        return 0
    fi
    echo "TESTS_FAILED: ${failures} failure(s)"
    return 1
}

main "$@"