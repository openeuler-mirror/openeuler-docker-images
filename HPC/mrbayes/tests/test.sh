#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="/usr/local/bin/mb"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local output rc line version_token="" version_count=0

    if [[ ! -x "${BINARY}" ]]; then
        printf 'FAIL: mb binary not executable: %s\n' "${BINARY}" >&2
        return 1
    fi

    if output="$("${BINARY}" -v 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: mb -v exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    while IFS= read -r line; do
        case "${line}" in
            "Version:"*)
                read -r _ version_token <<< "${line}"
                version_count=$((version_count + 1))
                ;;
        esac
    done <<< "${output}"

    if [[ "${version_count}" -ne 1 ]]; then
        printf 'FAIL: expected exactly one Version line, got %s in: %s\n' \
            "${version_count}" "${output}" >&2
        return 1
    fi

    if [[ "${version_token}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${version_token}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${version_token}"
}

test_analysis() {
    local input pfile tfile pstat con rc

    WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/mrbayes-test.XXXXXX")" || {
        printf 'FAIL: could not create temporary directory\n' >&2
        return 1
    }
    input="${WORK_DIR}/input.nex"

    cat > "${input}" <<'NEXUS'
#NEXUS
BEGIN DATA;
    DIMENSIONS NTAX=4 NCHAR=20;
    FORMAT DATATYPE=DNA MISSING=? GAP=-;
    MATRIX
    tax1 ACGTACGTACGTACGTACGT
    tax2 TGCATGCATGCATGCATGCA
    tax3 ACGTACGTACGTACGTACGA
    tax4 TGCATGCATGCATGCATGCT
    ;
END;
BEGIN MRBAYES;
    SET AUTOCLOSE=YES NOWARN=YES;
    MCMC NRUNS=1 NGEN=200 SAMPLEFREQ=10;
    SUMP;
    SUMT;
END;
NEXUS

    if (cd "${WORK_DIR}" && "${BINARY}" input.nex > "${WORK_DIR}/run.log" 2>&1); then
        :
    else
        rc=$?
        printf 'FAIL: mb input.nex exited %s\n' "${rc}" >&2
        tail -n 30 "${WORK_DIR}/run.log" >&2
        return 1
    fi

    if ! grep -q "Analysis completed in" "${WORK_DIR}/run.log"; then
        printf 'FAIL: MCMC analysis did not report completion\n' >&2
        tail -n 30 "${WORK_DIR}/run.log" >&2
        return 1
    fi

    pfile="${input}.p"
    tfile="${input}.t"
    pstat="${input}.pstat"
    con="${input}.con.tre"

    if [[ ! -s "${pfile}" ]]; then
        printf 'FAIL: parameter file missing or empty: %s\n' "${pfile}" >&2
        ls -l "${WORK_DIR}" >&2
        return 1
    fi

    if ! grep -Eq '^Gen[[:space:]]+lnLike[[:space:]]+lnPrior' "${pfile}"; then
        printf 'FAIL: parameter file lacks expected Gen/lnLike/lnPrior header\n' >&2
        head -n 3 "${pfile}" >&2
        return 1
    fi

    if ! grep -Eq '^[0-9]+[[:space:]]' "${pfile}"; then
        printf 'FAIL: parameter file contains no MCMC sample rows\n' >&2
        return 1
    fi

    if [[ ! -s "${tfile}" ]] || ! grep -q "tree gen\\." "${tfile}"; then
        printf 'FAIL: sampled tree file missing or contains no trees: %s\n' "${tfile}" >&2
        return 1
    fi

    if [[ ! -s "${pstat}" ]] || \
        ! grep -Eq '^Parameter[[:space:]]+Mean[[:space:]]+Variance' "${pstat}" || \
        ! grep -Eq '^TL[[:space:]]+-?[0-9]' "${pstat}"; then
        printf 'FAIL: SUMP summary file missing header or TL parameter row: %s\n' "${pstat}" >&2
        head -n 5 "${pstat}" >&2
        return 1
    fi

    if [[ ! -s "${con}" ]] || ! grep -q "begin trees;" "${con}" || \
        ! grep -Eq '^[[:space:]]*tree con_50_majrule = .*;' "${con}" || \
        ! grep -q "tax1" "${con}"; then
        printf 'FAIL: SUMT consensus tree file missing tree or taxon labels: %s\n' "${con}" >&2
        head -n 20 "${con}" >&2
        return 1
    fi

    printf 'PASS: MCMC sampling, parameter summary and consensus tree generated\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_analysis; then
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
