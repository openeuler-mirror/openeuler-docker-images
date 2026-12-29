#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"
BINARY="flye"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local output rc version_part

    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${BINARY}" >&2
        return 1
    fi

    if output="$("${BINARY}" --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: %s --version exited %s: %s\n' \
            "${BINARY}" "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! "${output}" =~ ^([0-9]+\.[0-9]+\.[0-9]+)-b[0-9]+$ ]]; then
        printf 'FAIL: unexpected flye version format: <%s>\n' "${output}" >&2
        return 1
    fi

    version_part="${BASH_REMATCH[1]}"
    if [[ "${version_part}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${output}"
}

test_toy_assembly() {
    local output rc pkg_dir reads_file out_dir validation

    if ! pkg_dir="$(python3 -c 'import flye, os; print(os.path.dirname(flye.__file__))' 2>&1)"; then
        printf 'FAIL: cannot locate installed flye package: %s\n' "${pkg_dir}" >&2
        return 1
    fi

    reads_file="${pkg_dir}/tests/data/ecoli_500kb_reads_hifi.fastq.gz"
    if [[ ! -s "${reads_file}" ]]; then
        printf 'FAIL: upstream toy reads not found: %s\n' "${reads_file}" >&2
        return 1
    fi

    WORK_DIR="$(mktemp -d)"
    out_dir="${WORK_DIR}/flye_toy_out"

    if output="$("${BINARY}" --pacbio-corr "${reads_file}" \
        --genome-size 500k --out-dir "${out_dir}" \
        --threads 2 --min-overlap 1000 --iterations 0 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: flye assembly exited %s\n%s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -s "${out_dir}/assembly.fasta" ]]; then
        printf 'FAIL: assembly.fasta missing or empty in %s\n' "${out_dir}" >&2
        return 1
    fi
    if [[ ! -s "${out_dir}/assembly_info.txt" ]]; then
        printf 'FAIL: assembly_info.txt missing or empty in %s\n' "${out_dir}" >&2
        return 1
    fi

    validation="$(python3 - "${out_dir}/assembly.fasta" 2>&1 <<'PY'
import sys

path = sys.argv[1]
contigs = 0
total_bases = 0
current_length = 0

with open(path, "r") as handle:
    for raw_line in handle:
        line = raw_line.strip()
        if not line:
            continue
        if line.startswith(">"):
            if contigs > 0 and current_length == 0:
                sys.exit("empty contig record")
            contigs += 1
            current_length = 0
        else:
            if contigs == 0:
                sys.exit("sequence data before first FASTA header")
            current_length += len(line)
            total_bases += len(line)

if contigs == 0:
    sys.exit("no contigs found in assembly.fasta")
if total_bases < 100000:
    sys.exit("assembled sequence too short: %d bases" % total_bases)

print("contigs=%d bases=%d" % (contigs, total_bases))
PY
)"
    rc=$?
    if (( rc != 0 )); then
        printf 'FAIL: invalid assembly.fasta: %s\n' "${validation}" >&2
        return 1
    fi

    printf 'PASS: toy assembly produced valid assembly (%s)\n' "${validation}"
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_toy_assembly; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
