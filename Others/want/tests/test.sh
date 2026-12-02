#!/bin/bash
# KunpengTest: version-evidence=upstream
#
# Functional test for WanT (want), an open-source suite for the study of
# coherent electronic transport in nanostructures.
#
# CI runs this file inside the image under test with `--entrypoint bash` and the
# script directory mounted read-only at /tmp/eptest. Injected env vars:
# EXPECTED_VERSION, DOCKER_NAMESPACE, DOCKER_PACKAGE, DOCKER_TAG, DOCKER_IMAGE.
#
# WanT is compiled from source (git tag want-${VERSION}) and its executables are
# copied into /usr/local/bin (see Dockerfile). The Fortran executables do not
# expose a --version flag and the source tree is removed after build, so there is
# no in-image semantic version source to compare against. The version is verified
# by the pipeline against the upstream tag (QEF/want, e.g. want-2.6.1); here we
# only assert real functionality.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WANT_BINS="wannier.x disentangle.x bands.x plot.x blc2wan.x conductor.x kgrid.x midpoint.x"

test_binaries() {
    local missing="" b
    for b in ${WANT_BINS}; do
        if ! command -v "${b}" >/dev/null 2>&1; then
            missing="${missing} ${b}"
        fi
    done
    if [ -n "${missing}" ]; then
        printf 'FAIL: missing WanT executables:%s\n' "${missing}"
        return 1
    fi
    printf 'PASS: WanT executables present in PATH\n'
}

test_kgrid() {
    local out count nlines
    if ! command -v kgrid.x >/dev/null 2>&1; then
        printf 'FAIL: kgrid.x not found in PATH\n'
        return 1
    fi
    out="$(printf '2 2 2\n0 0 0\n' | kgrid.x 2>/dev/null || true)"
    if [ -z "${out}" ]; then
        printf 'FAIL: kgrid.x produced no output\n'
        return 1
    fi
    count="$(printf '%s\n' "${out}" | sed -n '1p' | tr -d '[:space:]')"
    if [ "${count}" != "8" ]; then
        printf 'FAIL: kgrid.x 2x2x2 mesh reported <%s> k-points, expected 8\n' "${count}"
        return 1
    fi
    nlines="$(printf '%s\n' "${out}" | sed '1d' | grep -c '0\.25000000' || true)"
    if [ "${nlines}" != "8" ]; then
        printf 'FAIL: expected 8 k-point lines with weight 0.25000000, got %s\n' "${nlines}"
        return 1
    fi
    printf 'PASS: kgrid.x generated 2x2x2 Monkhorst-Pack grid (8 k-points, weight 0.25)\n'
}

main() {
    local failures=0
    test_binaries || failures=$((failures + 1))
    test_kgrid    || failures=$((failures + 1))
    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"
