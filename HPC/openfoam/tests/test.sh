#!/bin/bash
# KunpengTest: version-evidence=upstream
# KunpengTest functional test for OpenFOAM.
#
# The CI runs this script inside the image under test with a bash entrypoint,
# the script directory mounted read-only at /tmp/eptest, and the working
# directory set to /tmp/eptest.  EXPECTED_VERSION is injected and holds the
# image version directory name.
#
# The image ENTRYPOINT normally sources etc/bashrc and drops into a shell, but
# the CI overrides the entrypoint, so this script must locate the OpenFOAM
# installation, source its bashrc itself, and exercise a real mesh/solve
# pipeline (blockMesh + icoFoam on the legacy incompressible cavity tutorial).
#
# Version evidence is intentionally upstream-only: OpenFOAM-dev tags are
# development snapshots whose upstream etc/bashrc carries WM_PROJECT_VERSION=dev,
# and this image's Dockerfile rewrites that line from the build-time VERSION
# argument.  WM_PROJECT_VERSION is therefore a build-time declaration, not an
# independent software version source, so it must not be compared against
# EXPECTED_VERSION.  The pipeline verifies the image version against the
# upstream OpenFOAM-dev tag/commit; this script asserts real functionality.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WORKDIR=""
FOAM_DIR=""

cleanup() {
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

# OpenFOAM ships etc/bashrc at the root of the install tree.  The image
# installs it under /opt/OpenFOAM-v<VERSION> (foundation release) or
# /opt/OpenFOAM-dev (development snapshot); discover whichever is present.
find_openfoam_dir() {
    local d
    for d in /opt/OpenFOAM-v* /opt/OpenFOAM-dev /opt/OpenFOAM-*; do
        [ -d "${d}" ] || continue
        [ -f "${d}/etc/bashrc" ] || continue
        printf '%s\n' "${d}"
        return 0
    done
    return 1
}

# Source etc/bashrc once so PATH/LD_LIBRARY_PATH and WM_PROJECT_VERSION are
# available to every test case.
setup_environment() {
    FOAM_DIR="$(find_openfoam_dir)" || return 1
    # shellcheck disable=SC1090
    . "${FOAM_DIR}/etc/bashrc" || return 1
    return 0
}

# Confirm the sourced environment exposes the two solvers the functional test
# drives.  This is a real prerequisite check, not a version assertion.
test_environment() {
    local bin missing=""
    for bin in blockMesh icoFoam; do
        command -v "${bin}" >/dev/null 2>&1 || missing="${missing} ${bin}"
    done
    if [ -n "${missing}" ]; then
        printf 'FAIL: missing OpenFOAM commands:%s\n' "${missing}"
        return 1
    fi
    printf 'PASS: OpenFOAM environment provides blockMesh and icoFoam\n'
    return 0
}

# Run the incompressible lid-driven cavity tutorial: blockMesh generates the
# mesh (constant/polyMesh) and icoFoam time-steps the transient flow to the
# configured endTime.  In this release the tutorial was moved under the
# "legacy" tree, so the path below reflects the new location.  A completed
# icoFoam run writes a terminating "End" line, which is the success marker
# asserted below.
test_cavity_case() {
    local case_src case_dir log_mesh log_run rc
    case_src="${FOAM_DIR}/tutorials/legacy/incompressible/icoFoam/cavity/cavity"
    if [ ! -d "${case_src}" ]; then
        printf 'FAIL: cavity tutorial not found at %s\n' "${case_src}"
        return 1
    fi

    WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/openfoam-test.XXXXXX")" || {
        printf 'FAIL: cannot create temp directory\n'
        return 1
    }
    case_dir="${WORKDIR}/cavity"
    log_mesh="${WORKDIR}/log.blockMesh"
    log_run="${WORKDIR}/log.icoFoam"

    if ! cp -r "${case_src}" "${case_dir}"; then
        printf 'FAIL: cannot copy cavity tutorial into temp directory\n'
        return 1
    fi

    ( cd "${case_dir}" && blockMesh >"${log_mesh}" 2>&1 )
    rc=$?
    if [ "${rc}" -ne 0 ]; then
        printf 'FAIL: blockMesh exited %s (mesh generation)\n' "${rc}"
        return 1
    fi
    if [ ! -f "${case_dir}/constant/polyMesh/points" ]; then
        printf 'FAIL: blockMesh did not produce constant/polyMesh/points\n'
        return 1
    fi

    ( cd "${case_dir}" && icoFoam >"${log_run}" 2>&1 )
    rc=$?
    if [ "${rc}" -ne 0 ]; then
        printf 'FAIL: icoFoam exited %s (cavity solve)\n' "${rc}"
        return 1
    fi
    if ! grep -q '^End[[:space:]]*$' "${log_run}"; then
        printf 'FAIL: icoFoam did not finish (no terminating End line)\n'
        return 1
    fi

    printf 'PASS: cavity tutorial (blockMesh + icoFoam) ran to completion\n'
    return 0
}

main() {
    local failures=0

    if ! setup_environment; then
        printf 'FATAL: cannot locate and source the OpenFOAM environment\n'
        return 1
    fi

    test_environment || failures=$((failures + 1))
    test_cavity_case || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"
