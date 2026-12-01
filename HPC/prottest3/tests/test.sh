#!/bin/bash
# ProtTest 3 functional test (KunpengTest).
#
# Version evidence:
#   ProtTest 3 hard-codes its semantic version in upstream source as
#   ProtTest.versionNumber = "3.4.2"
#   (src/main/java/es/uvigo/darwin/prottest/ProtTest.java, tag 3.4.2-release)
#   and prints it in the run header as "ProtTest 3.4.2 ..." and
#   "Version:  3.4.2 : <date>".  The image version directory/tag appends the
#   literal "-release" channel suffix (Dockerfile ARG VERSION=3.4.2-release ->
#   refs/tags/3.4.2-release), so the semantic version is EXPECTED_VERSION with
#   the trailing "-release" removed; the tool-reported version is compared to
#   that value exactly.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

PROTTEST3="prottest3"
WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/prottest3-test.XXXXXX")"

cleanup() {
    [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ] && rm -rf "${WORKDIR}"
}
trap cleanup EXIT

write_alignment() {
    cat > "${WORKDIR}/alignment.phy" <<'PHY_EOF'
4 11
Seq1      MAFSAEDVKLM
Seq2      MAFSAEDVKLN
Seq3      MAFSAEDVKLP
Seq4      MAFSAEDVKLQ
PHY_EOF
}

# Run ProtTest 3 on the tiny PHYLIP alignment using a single JTT matrix and
# AIC ranking (default optimization strategy 0 = Fixed BIONJ JTT).  -log
# disabled keeps the run from writing prottest3_*.log files.  stdout+stderr
# are captured to a file; the function returns prottest3's exit status.
run_prottest() {
    write_alignment
    "${PROTTEST3}" -i "${WORKDIR}/alignment.phy" -JTT -AIC -log disabled \
        > "${WORKDIR}/analysis.out" 2>&1
}

test_help() {
    local out rc
    out="$("${PROTTEST3}" -h 2>&1)"
    rc=$?
    if [ "${rc}" -ne 0 ]; then
        printf 'FAIL: prottest3 -h exited %s\n' "${rc}" >&2
        return 1
    fi
    case "${out}" in
        *"Basic usage"*) : ;;
        *)
            printf 'FAIL: prottest3 -h did not print usage\n' >&2
            return 1
            ;;
    esac
    printf 'PASS: prottest3 -h prints usage and exits 0\n'
    return 0
}

test_version() {
    local rc out version expected_semver
    run_prottest
    rc=$?
    if [ "${rc}" -ne 0 ]; then
        printf 'FAIL: prottest3 analysis exited %s\n' "${rc}" >&2
        return 1
    fi
    out="$(<"${WORKDIR}/analysis.out")"
    version="$(printf '%s\n' "${out}" | sed -n 's/^Version:[[:space:]]*\([0-9][0-9.]*\).*/\1/p' | head -n 1)"
    expected_semver="${EXPECTED_VERSION%-release}"
    if [ -z "${version}" ]; then
        printf 'FAIL: could not parse version from run header\n' >&2
        return 1
    fi
    if [ "${version}" != "${expected_semver}" ]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${expected_semver}" "${version}" >&2
        return 1
    fi
    printf 'PASS: exact version: %s\n' "${version}"
    return 0
}

test_analysis() {
    local rc out
    run_prottest
    rc=$?
    if [ "${rc}" -ne 0 ]; then
        printf 'FAIL: prottest3 analysis exited %s\n' "${rc}" >&2
        return 1
    fi
    out="$(<"${WORKDIR}/analysis.out")"
    case "${out}" in
        *"Best model according to AIC: JTT"*) : ;;
        *)
            printf 'FAIL: AIC best-model result not found in output\n' >&2
            return 1
            ;;
    esac
    printf 'PASS: JTT AIC model selection produced best model\n'
    return 0
}

main() {
    local failures=0
    test_help      || failures=$((failures + 1))
    test_version   || failures=$((failures + 1))
    test_analysis  || failures=$((failures + 1))
    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
    return 1
}

main "$@"