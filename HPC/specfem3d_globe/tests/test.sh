#!/bin/bash

# SPECFEM3D_GLOBE ships its canonical version in the upstream source file
# <SPECFEM_HOME>/VERSION, which configure.ac consumes via
#   AC_INIT([Specfem3D_Globe], m4_include([VERSION]), ...)
# The image is built from a shallow clone of the upstream v<VERSION> git tag, so
# this file carries the exact upstream release version. It is compared exactly
# against EXPECTED_VERSION below (it is not a Dockerfile-written label nor a
# builder-invented VERSION file).

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

SPECFEM_HOME="${SPECFEM_HOME:-/opt/specfem3d_globe}"

WORKDIR=""
cleanup() {
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local v

    if [ ! -f "${SPECFEM_HOME}/VERSION" ]; then
        echo "FAIL: upstream VERSION file not found at ${SPECFEM_HOME}/VERSION"
        return 1
    fi

    v="$(tr -d '[:space:]' < "${SPECFEM_HOME}/VERSION")"
    if [ "${v}" = "${EXPECTED_VERSION}" ]; then
        echo "PASS: exact SPECFEM3D_GLOBE version ${v}"
        return 0
    fi

    echo "FAIL: expected version ${EXPECTED_VERSION}, got '${v}'"
    return 1
}

test_binaries() {
    local missing=""

    for b in xmeshfem3D xspecfem3D xcreate_header_file; do
        if ! command -v "${b}" >/dev/null 2>&1; then
            missing="${missing} ${b}"
        fi
    done

    if [ -n "${missing}" ]; then
        echo "FAIL: binaries not found in PATH:${missing}"
        return 1
    fi

    echo "PASS: mesher/solver/header binaries available"
    return 0
}

test_create_header_file() {
    local rc header f

    if ! command -v xcreate_header_file >/dev/null 2>&1; then
        echo "FAIL: xcreate_header_file not found in PATH"
        return 1
    fi

    if [ ! -f "${SPECFEM_HOME}/DATA/Par_file" ]; then
        echo "FAIL: ${SPECFEM_HOME}/DATA/Par_file not found"
        return 1
    fi

    WORKDIR="$(mktemp -d)"
    mkdir -p "${WORKDIR}/DATA" "${WORKDIR}/OUTPUT_FILES"

    for f in Par_file STATIONS CMTSOLUTION; do
        if [ -f "${SPECFEM_HOME}/DATA/${f}" ]; then
            cp "${SPECFEM_HOME}/DATA/${f}" "${WORKDIR}/DATA/${f}"
        fi
    done

    if ( cd "${WORKDIR}" && xcreate_header_file >/dev/null 2>&1 ); then
        rc=0
    else
        rc=$?
    fi

    if [ "${rc}" -ne 0 ]; then
        echo "FAIL: xcreate_header_file exited ${rc}"
        return 1
    fi

    header="${WORKDIR}/OUTPUT_FILES/values_from_mesher.h"
    if [ ! -s "${header}" ]; then
        echo "FAIL: values_from_mesher.h not produced"
        return 1
    fi

    if ! grep -q 'NSPEC_CRUST_MANTLE' "${header}"; then
        echo "FAIL: values_from_mesher.h missing NSPEC_CRUST_MANTLE"
        return 1
    fi

    echo "PASS: xcreate_header_file generated values_from_mesher.h with mesh sizes"
    return 0
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_binaries; then
        failures=$((failures + 1))
    fi
    if ! test_create_header_file; then
        failures=$((failures + 1))
    fi

    if [ "${failures}" -eq 0 ]; then
        echo "ALL_TESTS_PASSED"
        return 0
    fi

    echo "TESTS_FAILED: ${failures} failure(s)"
    return 1
}

main "$@"
