#!/bin/bash
# KunpengTest: version-evidence=upstream
# EXPECTED_VERSION is the upstream nanopack git ref (e.g. 4059a0a), which is not
# reported by any installed tool. The Dockerfile pins the individual tool
# versions from PyPI, so the assertions below verify those exact tool versions
# and exercise real NanoFilt/NanoStat data paths.
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_binaries_present() {
    local tool missing=""

    for tool in NanoPlot NanoStat NanoFilt NanoLyse NanoComp nanoQC; do
        if ! command -v "${tool}" >/dev/null 2>&1; then
            missing="${missing} ${tool}"
        fi
    done

    if [[ -n "${missing}" ]]; then
        printf 'FAIL: missing nanopack tools:%s\n' "${missing}" >&2
        return 1
    fi

    printf 'PASS: all nanopack tool binaries are present in PATH\n'
}

test_version_nanoplot() {
    local actual rc errfile
    errfile="${WORK_DIR}/NanoPlot.version.err"

    if actual="$(NanoPlot --version 2>"${errfile}")"; then
        :
    else
        rc=$?
        printf 'FAIL: NanoPlot --version exited %s: %s\n' \
            "${rc}" "$(<"${errfile}")" >&2
        return 1
    fi

    if [[ "${actual}" != "NanoPlot 1.48.0" ]]; then
        printf 'FAIL: NanoPlot version mismatch: expected=<NanoPlot 1.48.0> actual=<%s>\n' \
            "${actual}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${actual}"
}

test_version_nanostat() {
    local actual rc errfile
    errfile="${WORK_DIR}/NanoStat.version.err"

    if actual="$(NanoStat --version 2>"${errfile}")"; then
        :
    else
        rc=$?
        printf 'FAIL: NanoStat --version exited %s: %s\n' \
            "${rc}" "$(<"${errfile}")" >&2
        return 1
    fi

    if [[ "${actual}" != "NanoStat 1.6.0" ]]; then
        printf 'FAIL: NanoStat version mismatch: expected=<NanoStat 1.6.0> actual=<%s>\n' \
            "${actual}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${actual}"
}

test_version_nanofilt() {
    local actual rc errfile
    errfile="${WORK_DIR}/NanoFilt.version.err"

    if actual="$(NanoFilt --version 2>"${errfile}")"; then
        :
    else
        rc=$?
        printf 'FAIL: NanoFilt --version exited %s: %s\n' \
            "${rc}" "$(<"${errfile}")" >&2
        return 1
    fi

    if [[ "${actual}" != "NanoFilt 2.8.0" ]]; then
        printf 'FAIL: NanoFilt version mismatch: expected=<NanoFilt 2.8.0> actual=<%s>\n' \
            "${actual}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${actual}"
}

test_nanofilt_filter() {
    local input="${WORK_DIR}/filter_input.fastq"
    local logfile="${WORK_DIR}/NanoFilt.log"
    local errfile="${WORK_DIR}/nanofilt.err"
    local seq16="ACGTACGTACGTACGT"
    local qual16="IIIIIIIIIIIIIIII"
    local expected actual rc

    printf '@read1\n%s\n+\n%s\n@read2\nACGTACGT\n+\nIIIIIIII\n@read3\n%s\n+\n++++++++++++++++\n' \
        "${seq16}" "${qual16}" "${seq16}" > "${input}"

    if actual="$(NanoFilt -q 12 -l 10 --headcrop 2 --logfile "${logfile}" \
        < "${input}" 2>"${errfile}")"; then
        :
    else
        rc=$?
        printf 'FAIL: NanoFilt filter exited %s: %s\n' \
            "${rc}" "$(<"${errfile}")" >&2
        return 1
    fi

    expected=$'@read1\n'"${seq16:2}"$'\n+\n'"${qual16:2}"
    if [[ "${actual}" != "${expected}" ]]; then
        printf 'FAIL: NanoFilt output mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${actual}" >&2
        return 1
    fi

    printf 'PASS: NanoFilt filtered short/low-quality reads and trimmed 2 leading bases\n'
}

test_nanostat_stats() {
    local fastq="${WORK_DIR}/stats_input.fastq"
    local outdir="${WORK_DIR}/statreports"
    local report="${outdir}/report.txt"
    local errfile="${WORK_DIR}/nanostat.err"
    local rc

    printf '@read1\nACGTACGTAC\n+\nIIIIIIIIII\n@read2\nACGTACGTACGTACGTACGT\n+\nIIIIIIIIIIIIIIIIIIII\n@read3\nACGT\n+\nIIII\n@read4\nACGTACGTACGT\n+\n++++++++++++\n@read5\nACGTACGTACGTACGT\n+\nIIIIIIIIIIIIIIII\n' > "${fastq}"

    if NanoStat --fastq "${fastq}" --outdir "${outdir}" --name report.txt \
        2>"${errfile}"; then
        :
    else
        rc=$?
        printf 'FAIL: NanoStat exited %s: %s\n' \
            "${rc}" "$(<"${errfile}")" >&2
        return 1
    fi

    if [[ ! -s "${report}" ]]; then
        printf 'FAIL: NanoStat did not write report: %s\n' "${report}" >&2
        return 1
    fi

    if ! grep -Eq '^Number of reads:[[:space:]]+5\.0$' "${report}"; then
        printf 'FAIL: NanoStat report missing "Number of reads: 5.0": %s\n' \
            "$(<"${report}")" >&2
        return 1
    fi

    if ! grep -Eq '^Total bases:[[:space:]]+62\.0$' "${report}"; then
        printf 'FAIL: NanoStat report missing "Total bases: 62.0": %s\n' \
            "$(<"${report}")" >&2
        return 1
    fi

    if ! grep -Eq '^Read length N50:[[:space:]]+16\.0$' "${report}"; then
        printf 'FAIL: NanoStat report missing "Read length N50: 16.0": %s\n' \
            "$(<"${report}")" >&2
        return 1
    fi

    printf 'PASS: NanoStat computed report with 5 reads, 62 bases and N50 16\n'
}

main() {
    local failures=0

    if ! WORK_DIR="$(mktemp -d)"; then
        printf 'FAIL: unable to create temporary work directory\n' >&2
        printf 'TESTS_FAILED: 1 failure(s)\n' >&2
        return 1
    fi

    if ! test_binaries_present; then
        failures=$((failures + 1))
    fi
    if ! test_version_nanoplot; then
        failures=$((failures + 1))
    fi
    if ! test_version_nanostat; then
        failures=$((failures + 1))
    fi
    if ! test_version_nanofilt; then
        failures=$((failures + 1))
    fi
    if ! test_nanofilt_filter; then
        failures=$((failures + 1))
    fi
    if ! test_nanostat_stats; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
    return 0
}

main "$@"
