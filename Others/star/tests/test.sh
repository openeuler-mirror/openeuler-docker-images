#!/bin/bash
set -euo pipefail

# STAR is a batch CLI RNA-seq aligner. This test verifies the compiled version
# and exercises the real core data path: build a tiny genome index from a FASTA
# file, align a FASTQ read against it, and inspect the resulting SAM record.
# The Dockerfile copies the executable to /usr/local/bin/STAR and runs as root
# in /data; this script only uses a temporary directory for test data.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="/usr/local/bin/STAR"

# The image version directory is 2.7.11, while the Dockerfile pins the upstream
# STAR tag 2.7.11b whose compiled STAR_VERSION is "2.7.11b". Compare the
# reported value exactly against that known release label; never accept a
# different STAR version or a substring match.
EXPECTED_APP_VERSION="${EXPECTED_VERSION}"
case "${EXPECTED_VERSION}" in
    2.7.11|2.7.11b)
        EXPECTED_APP_VERSION="2.7.11b"
        ;;
esac

WORKDIR=""

cleanup() {
    if [[ -n "${WORKDIR}" && -d "${WORKDIR}" ]]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

fail() {
    printf 'FAIL: %s\n' "$*" >&2
}

find_binary() {
    local found
    if [[ -x "${BINARY}" ]]; then
        return 0
    fi
    if found="$(command -v STAR 2>/dev/null)"; then
        if [[ -n "${found}" && -x "${found}" ]]; then
            BINARY="${found}"
            return 0
        fi
    fi
    return 1
}

test_version() {
    local output rc

    if ! find_binary; then
        fail "STAR binary not found at ${BINARY} or on PATH"
        return 1
    fi

    if output="$("${BINARY}" --version 2>&1)"; then
        :
    else
        rc=$?
        fail "STAR --version exited ${rc}: ${output}"
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_APP_VERSION}" ]]; then
        fail "version mismatch: expected=<${EXPECTED_APP_VERSION}> actual=<${output}>"
        return 1
    fi

    printf 'PASS: exact STAR version: %s\n' "${output}"
}

build_test_data() {
    local i state c genome_seq read_seq

    state=123456789
    genome_seq=""
    for ((i = 0; i < 5000; i++)); do
        state=$(( (1103515245 * state + 12345) & 0x7fffffff ))
        case $(( (state / 65536) % 4 )) in
            0) c=A ;;
            1) c=C ;;
            2) c=G ;;
            *) c=T ;;
        esac
        genome_seq+="${c}"
    done

    read_seq="${genome_seq:2000:60}"

    mkdir -p "${WORKDIR}/genome"
    printf '>chr1\n%s\n' "${genome_seq}" > "${WORKDIR}/genome.fa"
    {
        printf '@read1\n%s\n+\n' "${read_seq}"
        printf '%*s' 60 '' | tr ' ' 'I'
        printf '\n'
    } > "${WORKDIR}/reads.fastq"
}

test_genome_generate() {
    local output rc f

    if output="$(cd "${WORKDIR}" && "${BINARY}" --runMode genomeGenerate --runThreadN 1 \
            --genomeDir "${WORKDIR}/genome" \
            --genomeFastaFiles "${WORKDIR}/genome.fa" \
            --genomeSAindexNbases 4 2>&1)"; then
        :
    else
        rc=$?
        fail "STAR --runMode genomeGenerate exited ${rc}: ${output}"
        return 1
    fi

    for f in genomeParameters.txt SA SAindex chrName.txt; do
        if [[ ! -s "${WORKDIR}/genome/${f}" ]]; then
            fail "genomeGenerate did not produce ${WORKDIR}/genome/${f}"
            return 1
        fi
    done

    if ! grep -q '^genomeSAindexNbases' "${WORKDIR}/genome/genomeParameters.txt"; then
        fail "genomeParameters.txt does not record genomeSAindexNbases"
        return 1
    fi

    printf 'PASS: genome index generated (SA, SAindex, genomeParameters.txt)\n'
}

test_alignment() {
    local output rc sam qname flag rname pos mapq cigar rest found

    sam="${WORKDIR}/out/Aligned.out.sam"
    mkdir -p "${WORKDIR}/out"

    if output="$(cd "${WORKDIR}" && "${BINARY}" --runThreadN 1 \
            --genomeDir "${WORKDIR}/genome" \
            --readFilesIn "${WORKDIR}/reads.fastq" \
            --outFileNamePrefix "${WORKDIR}/out/" 2>&1)"; then
        :
    else
        rc=$?
        fail "STAR alignment exited ${rc}: ${output}"
        return 1
    fi

    if [[ ! -s "${sam}" ]]; then
        fail "alignment did not produce ${sam}"
        return 1
    fi

    if ! grep -q '^@SQ[[:space:]]*SN:chr1' "${sam}"; then
        fail "SAM header does not declare chromosome chr1"
        return 1
    fi

    found=0
    while IFS=$'\t' read -r qname flag rname pos mapq cigar rest; do
        [[ "${qname}" == @* ]] && continue
        if [[ "${qname}" == "read1" ]]; then
            found=1
            if (( (flag & 4) != 0 )); then
                fail "read1 is flagged unmapped in ${sam}"
                return 1
            fi
            if [[ "${rname}" != "chr1" ]]; then
                fail "read1 mapped to unexpected reference: ${rname}"
                return 1
            fi
            if (( pos != 2001 )); then
                fail "read1 mapped to unexpected position: ${pos} (expected 2001)"
                return 1
            fi
            if [[ "${cigar}" != "60M" ]]; then
                fail "read1 has unexpected CIGAR: ${cigar} (expected 60M)"
                return 1
            fi
            break
        fi
    done < "${sam}"

    if (( found == 0 )); then
        fail "no SAM alignment record for read1 in ${sam}"
        return 1
    fi

    printf 'PASS: read1 aligned to chr1:2001 with CIGAR 60M\n'
}

main() {
    local failures=0

    WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/star-test.XXXXXX")"
    if [[ ! -d "${WORKDIR}" ]]; then
        printf 'FAIL: cannot create temporary working directory\n' >&2
        return 1
    fi

    if ! find_binary; then
        printf 'FATAL: STAR binary not found\n' >&2
        return 1
    fi

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! build_test_data; then
        printf 'FAIL: could not create STAR test input files\n' >&2
        failures=$((failures + 1))
    fi
    if ! test_genome_generate; then
        failures=$((failures + 1))
    fi
    if ! test_alignment; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
