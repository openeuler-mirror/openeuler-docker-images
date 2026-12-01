#!/bin/bash
# KunpengTest: version-evidence=upstream
# Functional test for IRVSP (irvsp + vasp2trace).
#
# CI runs this file inside the image under test with --entrypoint bash and the
# script directory mounted read-only at /tmp/eptest. Injected env vars:
# EXPECTED_VERSION, DOCKER_NAMESPACE, DOCKER_PACKAGE, DOCKER_TAG, DOCKER_IMAGE.
#
# IRVSP is a Fortran DFT post-processor compiled from source. Its binaries
# (irvsp, vasp2trace) print no --version / semantic version string, so no
# EXPECTED_VERSION comparison is possible inside the image. The version is
# checked by the pipeline against the upstream evidence ("2.0" == the v2
# source series src_irvsp_v2, "3dd4dad" == the pinned upstream git commit).

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

IRVSP_BIN="irvsp"
VASP2TRACE_BIN="vasp2trace"

find_bin() {
    local name="$1" p
    command -v "${name}" 2>/dev/null && return 0
    for p in /usr/local/bin/"${name}" /usr/bin/"${name}" /bin/"${name}"; do
        if [ -x "${p}" ]; then
            printf '%s\n' "${p}"
            return 0
        fi
    done
    return 1
}

test_binaries_present() {
    local irvsp vasp2trace
    irvsp="$(find_bin "${IRVSP_BIN}")"
    vasp2trace="$(find_bin "${VASP2TRACE_BIN}")"
    if [ -z "${irvsp}" ] || [ -z "${vasp2trace}" ]; then
        printf 'FAIL: binaries missing (irvsp=%s vasp2trace=%s)\n' \
            "${irvsp:-<none>}" "${vasp2trace:-<none>}"
        return 1
    fi
    printf 'PASS: irvsp and vasp2trace binaries present and executable\n'
    return 0
}

test_irvsp_usage() {
    local bin out
    bin="$(find_bin "${IRVSP_BIN}")"
    if [ -z "${bin}" ]; then
        printf 'FAIL: irvsp binary not found\n'
        return 1
    fi
    out="$("${bin}" 2>&1 || true)"
    if printf '%s\n' "${out}" | grep -Fq '###$: irvsp -sg'; then
        printf 'PASS: irvsp executes and prints its usage banner\n'
        return 0
    fi
    printf 'FAIL: irvsp usage banner not found, got: %s\n' \
        "$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-200)"
    return 1
}

test_irvsp_spacegroup() {
    local bin out
    bin="$(find_bin "${IRVSP_BIN}")"
    if [ -z "${bin}" ]; then
        printf 'FAIL: irvsp binary not found\n'
        return 1
    fi
    out="$(GFORTRAN_UNBUFFERED_PRECONNECTED=y "${bin}" -sg 166 -v 2 2>&1 || true)"
    if printf '%s\n' "${out}" | grep -Fq 'for SG #166' \
        && printf '%s\n' "${out}" | grep -Fq 'Version II'; then
        printf 'PASS: irvsp parses -sg/-v and selects space group #166 for SK computation\n'
        return 0
    fi
    printf 'FAIL: irvsp did not report SG #166 / Version II, got: %s\n' \
        "$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-200)"
    return 1
}

test_irvsp_data() {
    local data="${IRVSPDATA:-}"
    if [ -z "${data}" ]; then
        printf 'FAIL: IRVSPDATA environment variable is not set\n'
        return 1
    fi
    if [ -f "${data}/kLittleGroups/kLG_166.data" ]; then
        printf 'PASS: IRVSP BCS space-group data library present under %s\n' "${data}"
        return 0
    fi
    printf 'FAIL: IRVSP data library missing: %s/kLittleGroups/kLG_166.data\n' "${data}"
    return 1
}

test_vasp2trace() {
    local bin out
    bin="$(find_bin "${VASP2TRACE_BIN}")"
    if [ -z "${bin}" ]; then
        printf 'FAIL: vasp2trace binary not found\n'
        return 1
    fi
    out="$("${bin}" 5 5 2>&1 || true)"
    if printf '%s\n' "${out}" | grep -Fq 'The given numbers of occupied bands'; then
        printf 'PASS: vasp2trace executes and parses its band-number arguments\n'
        return 0
    fi
    printf 'FAIL: vasp2trace did not report the occupied band numbers, got: %s\n' \
        "$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-200)"
    return 1
}

main() {
    local failures=0
    test_binaries_present || failures=$((failures + 1))
    test_irvsp_usage      || failures=$((failures + 1))
    test_irvsp_spacegroup || failures=$((failures + 1))
    test_irvsp_data       || failures=$((failures + 1))
    test_vasp2trace       || failures=$((failures + 1))
    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"