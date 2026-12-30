#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WTDBG2="wtdbg2"
WTPOA_CNS="wtpoa-cns"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_wtdbg2_version() {
    local output rc

    if ! command -v "${WTDBG2}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${WTDBG2}" >&2
        return 1
    fi

    if output="$("${WTDBG2}" -V 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: %s -V exited %s: %s\n' "${WTDBG2}" "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "wtdbg2 ${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<wtdbg2 %s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact wtdbg2 version: %s\n' "${output}"
}

test_wtpoa_cns_version() {
    local output rc

    if ! command -v "${WTPOA_CNS}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${WTPOA_CNS}" >&2
        return 1
    fi

    if output="$("${WTPOA_CNS}" -V 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: %s -V exited %s: %s\n' "${WTPOA_CNS}" "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "wtpoa-cns ${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<wtpoa-cns %s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact wtpoa-cns version: %s\n' "${output}"
}

test_assembly_pipeline() {
    local output rc result

    if ! WORK_DIR="$(mktemp -d)"; then
        printf 'FAIL: unable to create temporary directory\n' >&2
        return 1
    fi

    if ! awk -v out_dir="${WORK_DIR}" 'BEGIN {
        x = 123456789;
        s = "";
        for (i = 0; i < 20000; i++) {
            x = (48271 * x) % 2147483647;
            b = x % 4;
            if (b == 0) s = s "A";
            else if (b == 1) s = s "C";
            else if (b == 2) s = s "G";
            else s = s "T";
        }
        print s > (out_dir "/genome.txt");
        idx = 0;
        for (start = 1; start <= 12001; start += 100) {
            print ">r" idx > (out_dir "/reads.fa");
            print substr(s, start, 8000) > (out_dir "/reads.fa");
            idx++;
        }
    }'; then
        printf 'FAIL: unable to generate synthetic reads\n' >&2
        return 1
    fi

    if output="$("${WTDBG2}" -x rs -g 20k -t 2 -i "${WORK_DIR}/reads.fa" -fo "${WORK_DIR}/assembly" -f 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: wtdbg2 assembly exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -s "${WORK_DIR}/assembly.ctg.lay.gz" ]]; then
        printf 'FAIL: assembly layout missing or empty: %s\n' \
            "${WORK_DIR}/assembly.ctg.lay.gz" >&2
        return 1
    fi

    if output="$("${WTPOA_CNS}" -t 2 -i "${WORK_DIR}/assembly.ctg.lay.gz" -fo "${WORK_DIR}/assembly.ctg.fa" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: wtpoa-cns consensus exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -s "${WORK_DIR}/assembly.ctg.fa" ]]; then
        printf 'FAIL: consensus FASTA missing or empty: %s\n' \
            "${WORK_DIR}/assembly.ctg.fa" >&2
        return 1
    fi

    result="$(awk -v gfile="${WORK_DIR}/genome.txt" '
        BEGIN {
            while ((getline line < gfile) > 0) genome = genome line;
            close(gfile);
        }
        /^>/ { next }
        { seq = seq $0 }
        END {
            motif = substr(genome, 5001, 40);
            rcseq = "";
            for (i = length(motif); i >= 1; i--) {
                c = substr(motif, i, 1);
                if (c == "A") rcseq = rcseq "T";
                else if (c == "T") rcseq = rcseq "A";
                else if (c == "C") rcseq = rcseq "G";
                else if (c == "G") rcseq = rcseq "C";
                else rcseq = rcseq c;
            }
            has_motif = (index(seq, motif) > 0 || index(seq, rcseq) > 0);
            if (length(seq) >= 10000 && has_motif) {
                print "OK " length(seq);
            } else {
                print "BAD length=" length(seq) " motif=" has_motif;
            }
        }
    ' "${WORK_DIR}/assembly.ctg.fa" 2>&1)"
    rc=$?

    if (( rc != 0 )); then
        printf 'FAIL: consensus verification command exited %s: %s\n' \
            "${rc}" "${result}" >&2
        return 1
    fi

    if [[ "${result}" != OK\ * ]]; then
        printf 'FAIL: consensus does not reproduce synthetic genome: %s\n' \
            "${result}" >&2
        return 1
    fi

    printf 'PASS: assembly and consensus pipeline reproduces synthetic genome (%s bases)\n' \
        "${result#OK }"
}

main() {
    local failures=0

    if ! test_wtdbg2_version; then
        failures=$((failures + 1))
    fi
    if ! test_wtpoa_cns_version; then
        failures=$((failures + 1))
    fi
    if ! test_assembly_pipeline; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
