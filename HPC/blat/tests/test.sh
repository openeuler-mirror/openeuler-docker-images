#!/bin/bash
# KunpengTest: version-evidence=upstream

# The image's binary is `blat`, a copy of pblat (github.com/icebert/pblat),
# built from source checked out at the release tag named by EXPECTED_VERSION.
# pblat does not print its release version: running it without the required
# 4 arguments only prints a usage banner carrying an embedded upstream BLAT
# engine version identifier, which uses a different scheme than the pblat
# release tag.  There is also no package metadata in the image exposing the
# release version, so the release version is verified externally by the
# pipeline against the upstream tag.  Inside the image we assert real
# alignment functionality only.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BLAT_BIN="blat"

WORKDIR=""
cleanup() {
    [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ] && rm -rf "${WORKDIR}"
}
trap cleanup EXIT

test_binary() {
    if command -v "${BLAT_BIN}" >/dev/null 2>&1; then
        printf 'PASS: blat binary available on PATH\n'
        return 0
    fi
    printf 'FAIL: blat binary not found on PATH\n'
    return 1
}

test_alignment() {
    local db query psl out rc line matches qlen
    local QUERY_SEQ TARGET_EXT

    WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/blat-test.XXXXXX")"
    db="${WORKDIR}/db.fa"
    query="${WORKDIR}/query.fa"
    psl="${WORKDIR}/out.psl"

    # The query is an exact prefix of the target.  A single-threaded, default
    # DNA/DNA blat run must index the target, align the query, and write a PSL
    # line whose match count equals the query length.
    QUERY_SEQ="GATCACTGACCCATGGTACGATGCTAGCTAGCTAGCTAGCTAGCTAGCTAGCTAGCTCGTACGTA"
    TARGET_EXT="TGCATGCAACTGACTGATGCTAGCTGACTGAGTACTGACTGATGCTAGCATGCTAGCATGCTAGCATGCTAGCTGACTGATCGATCGATCGATGCTAGCTAG"

    printf '>query1\n%s\n' "${QUERY_SEQ}" > "${query}"
    printf '>target1\n%s%s\n' "${QUERY_SEQ}" "${TARGET_EXT}" > "${db}"

    qlen=${#QUERY_SEQ}

    out="$( "${BLAT_BIN}" "${db}" "${query}" "${psl}" 2>&1 )"
    rc=$?
    if [ "${rc}" -ne 0 ]; then
        printf 'FAIL: blat exited %s: %s\n' "${rc}" "${out}"
        return 1
    fi
    if [ ! -s "${psl}" ]; then
        printf 'FAIL: blat produced no PSL output\n'
        return 1
    fi

    line="$(grep -F 'query1' "${psl}" | head -n 1)"
    if [ -z "${line}" ]; then
        printf 'FAIL: no alignment line for query1 in PSL output\n'
        return 1
    fi

    matches="$(printf '%s\n' "${line}" | cut -f1)"
    if [ "${matches}" != "${qlen}" ]; then
        printf 'FAIL: expected %s matches, got %s\n' "${qlen}" "${matches}"
        return 1
    fi
    case "${line}" in
        *target1*) ;;
        *) printf 'FAIL: alignment line missing target name target1\n'; return 1 ;;
    esac

    printf 'PASS: blat aligned query1 (%s bp) to target1 with %s matches\n' "${qlen}" "${matches}"
    return 0
}

main() {
    local failures=0

    test_binary    || failures=$((failures + 1))
    test_alignment || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"
